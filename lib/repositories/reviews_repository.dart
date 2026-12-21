import '../models/review_record.dart';
import '../services/reviews_local_db.dart';
import '../services/reviews_remote_db.dart';

class ReviewsRepository {
  ReviewsRepository({
    ReviewsLocalDataSource? localDataSource,
    ReviewsRemoteDataSource? remoteDataSource,
  })  : _local = localDataSource ?? SqliteReviewsDb(),
        _remote = remoteDataSource ?? FirestoreReviewsDb();

  final ReviewsLocalDataSource _local;
  final ReviewsRemoteDataSource _remote;

  Future<void> init() => _local.init();

  Future<List<ReviewRecord>> getLocalReviews(String movieId) {
    return _local.getReviewsForMovie(movieId);
  }

  Future<List<ReviewRecord>> getLocalReviewsByUser(String userId) {
    return _local.getReviewsByUser(userId);
  }

  Future<ReviewRecord> saveReview({
    required String movieId,
    required String userId,
    required String authorName,
    required ReviewVerdict verdict,
    required String comment,
  }) async {
    final now = DateTime.now().toUtc();
    final id = ReviewRecord.composeId(movieId, userId);
    final existing = await _local.getById(id);

    final record = ReviewRecord(
      id: id,
      movieId: movieId,
      userId: userId,
      authorName: authorName,
      verdict: verdict,
      comment: comment.trim(),
      createdAt: (existing != null && !existing.isDeleted)
          ? existing.createdAt
          : now,
      updatedAt: now,
      syncStatus: ReviewSyncStatus.pendingUpsert,
      isDeleted: false,
    );

    // Local-first write so UI updates immediately even offline.
    await _local.upsert(record);

    try {
      await _remote.upsertReview(record);
      final synced = record.copyWith(syncStatus: ReviewSyncStatus.synced);
      await _local.upsert(synced);
      return synced;
    } catch (_) {
      return record;
    }
  }

  Future<void> deleteReview({
    required String movieId,
    required String userId,
  }) async {
    final now = DateTime.now().toUtc();
    final id = ReviewRecord.composeId(movieId, userId);
    final existing = await _local.getById(id);

    final tombstone = ReviewRecord(
      id: id,
      movieId: movieId,
      userId: userId,
      authorName: existing?.authorName ?? '',
      verdict: existing?.verdict ?? ReviewVerdict.good,
      comment: existing?.comment ?? '',
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      syncStatus: ReviewSyncStatus.pendingDelete,
      isDeleted: true,
    );

    await _local.upsert(tombstone);

    try {
      await _remote.deleteReview(movieId, userId);
      await _local.hardDelete(id);
    } catch (_) {
      // Retain pendingDelete tombstone so cloud pull won't restore it.
    }
  }

  /// Pushes pending additions, edits, and deletions scoped to [userId].
  Future<void> syncPendingForUser(String userId) async {
    final pending = await _local.getPendingForUser(userId);
    for (final record in pending) {
      if (record.syncStatus == ReviewSyncStatus.pendingUpsert) {
        try {
          await _remote.upsertReview(record);
          await _local.upsert(
            record.copyWith(syncStatus: ReviewSyncStatus.synced),
          );
        } catch (_) {
          // Keep pendingUpsert for next retry.
        }
      } else if (record.syncStatus == ReviewSyncStatus.pendingDelete) {
        try {
          await _remote.deleteReview(record.movieId, record.userId);
          await _local.hardDelete(record.id);
        } catch (_) {
          // Keep pendingDelete tombstone for next retry.
        }
      }
    }
  }

  Future<List<ReviewRecord>> fetchAndMergeReviews(
    String movieId, {
    String? currentUserId,
  }) async {
    if (currentUserId != null && currentUserId.isNotEmpty) {
      await syncPendingForUser(currentUserId);
    }

    final cloudReviews = await _remote.fetchReviews(movieId);
    await _local.replaceSyncedReviewsForMovie(movieId, cloudReviews);
    return _local.getReviewsForMovie(movieId);
  }

  /// Syncs pending reviews and restores the signed-in user's cloud reviews locally.
  Future<List<ReviewRecord>> syncUserReviewsFromCloud(String userId) async {
    await syncPendingForUser(userId);

    final cloudReviews = await _remote.fetchUserReviews(userId);
    final cloudById = {for (final r in cloudReviews) r.id: r};

    // Upsert cloud reviews into SQLite unless there is a newer pending local change.
    for (final cloud in cloudReviews) {
      final local = await _local.getById(cloud.id);
      if (local != null && local.syncStatus != ReviewSyncStatus.synced) {
        continue;
      }
      await _local.upsert(
        cloud.copyWith(
          syncStatus: ReviewSyncStatus.synced,
          isDeleted: false,
        ),
      );
    }

    // Remove previously-synced local reviews for this user that were deleted on another device.
    if (cloudReviews.isNotEmpty) {
      final localUserReviews = await _local.getReviewsByUser(userId);
      for (final local in localUserReviews) {
        if (local.syncStatus == ReviewSyncStatus.synced &&
            !cloudById.containsKey(local.id)) {
          await _local.hardDelete(local.id);
        }
      }
    }

    return _local.getReviewsByUser(userId);
  }
}
