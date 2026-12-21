import 'package:cinevo/models/review_record.dart';
import 'package:cinevo/repositories/reviews_repository.dart';
import 'package:cinevo/services/reviews_local_db.dart';
import 'package:cinevo/services/reviews_remote_db.dart';
import 'package:flutter_test/flutter_test.dart';

class InMemoryLocalReviewsDb implements ReviewsLocalDataSource {
  final Map<String, ReviewRecord> _rows = {};

  @override
  Future<void> init() async {}

  @override
  Future<List<ReviewRecord>> getReviewsForMovie(String movieId) async {
    final active = _rows.values
        .where((r) => r.movieId == movieId && !r.isDeleted)
        .toList();
    active.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return active;
  }

  @override
  Future<List<ReviewRecord>> getReviewsByUser(String userId) async {
    final active = _rows.values
        .where((r) => r.userId == userId && !r.isDeleted)
        .toList();
    active.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return active;
  }

  @override
  Future<List<ReviewRecord>> getPendingForUser(String userId) async {
    return _rows.values
        .where(
          (r) => r.userId == userId && r.syncStatus != ReviewSyncStatus.synced,
        )
        .toList();
  }

  @override
  Future<ReviewRecord?> getById(String id) async => _rows[id];

  @override
  Future<void> upsert(ReviewRecord record) async {
    _rows[record.id] = record;
  }

  @override
  Future<void> hardDelete(String id) async {
    _rows.remove(id);
  }

  @override
  Future<void> replaceSyncedReviewsForMovie(
    String movieId,
    List<ReviewRecord> cloudReviews,
  ) async {
    _rows.removeWhere(
      (_, r) =>
          r.movieId == movieId && r.syncStatus == ReviewSyncStatus.synced,
    );

    final pendingIds = _rows.values
        .where(
          (r) =>
              r.movieId == movieId && r.syncStatus != ReviewSyncStatus.synced,
        )
        .map((r) => r.id)
        .toSet();

    for (final cloud in cloudReviews) {
      if (pendingIds.contains(cloud.id)) continue;
      _rows[cloud.id] = cloud.copyWith(
        syncStatus: ReviewSyncStatus.synced,
        isDeleted: false,
      );
    }
  }
}

class FakeRemoteReviewsDb implements ReviewsRemoteDataSource {
  final Map<String, Map<String, ReviewRecord>> _byMovie = {};
  bool isOnline = true;

  Map<String, ReviewRecord> bucket(String movieId) =>
      _byMovie.putIfAbsent(movieId, () => {});

  @override
  Future<List<ReviewRecord>> fetchReviews(
    String movieId, {
    int limit = 25,
  }) async {
    if (!isOnline) throw Exception('Network unavailable');
    final list = bucket(movieId)
        .values
        .map((r) => r.copyWith(syncStatus: ReviewSyncStatus.synced))
        .toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list.take(limit).toList();
  }

  @override
  Future<List<ReviewRecord>> fetchUserReviews(String uid) async {
    if (!isOnline) throw Exception('Network unavailable');
    final list = <ReviewRecord>[];
    for (final movieMap in _byMovie.values) {
      final review = movieMap[uid];
      if (review != null) {
        list.add(review.copyWith(syncStatus: ReviewSyncStatus.synced));
      }
    }
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<void> upsertReview(ReviewRecord record) async {
    if (!isOnline) throw Exception('Network unavailable');
    bucket(record.movieId)[record.userId] = record.copyWith(
      syncStatus: ReviewSyncStatus.synced,
      isDeleted: false,
    );
  }

  @override
  Future<void> deleteReview(String movieId, String userId) async {
    if (!isOnline) throw Exception('Network unavailable');
    bucket(movieId).remove(userId);
  }
}

void main() {
  late InMemoryLocalReviewsDb localDb;
  late FakeRemoteReviewsDb remoteDb;
  late ReviewsRepository repository;

  setUp(() async {
    localDb = InMemoryLocalReviewsDb();
    remoteDb = FakeRemoteReviewsDb();
    repository = ReviewsRepository(
      localDataSource: localDb,
      remoteDataSource: remoteDb,
    );
    await repository.init();
  });

  test('empty reviews returns empty list without error', () async {
    expect(await repository.getLocalReviews('tt0468569'), isEmpty);
  });

  test('offline review upsert & delete sync cleanly on reconnect', () async {
    const movieId = 'tt0468569';
    const uid = 'user-1';

    // Offline write
    remoteDb.isOnline = false;
    final saved = await repository.saveReview(
      movieId: movieId,
      userId: uid,
      authorName: 'alex',
      verdict: ReviewVerdict.masterpiece,
      comment: 'Unforgettable cinema.',
    );

    expect(saved.syncStatus, ReviewSyncStatus.pendingUpsert);
    expect((await repository.getLocalReviews(movieId)).length, 1);
    expect(remoteDb.bucket(movieId), isEmpty);

    // Reconnect and sync
    remoteDb.isOnline = true;
    final merged = await repository.fetchAndMergeReviews(
      movieId,
      currentUserId: uid,
    );
    expect(merged.length, 1);
    expect(merged.first.syncStatus, ReviewSyncStatus.synced);
    expect(merged.first.verdict, ReviewVerdict.masterpiece);
    expect(remoteDb.bucket(movieId).containsKey(uid), isTrue);

    // Offline delete
    remoteDb.isOnline = false;
    await repository.deleteReview(movieId: movieId, userId: uid);
    expect(await repository.getLocalReviews(movieId), isEmpty);
    expect(remoteDb.bucket(movieId).containsKey(uid), isTrue);

    // Reconnect: deleted review must be removed from cloud and not restored
    remoteDb.isOnline = true;
    final afterDelete = await repository.fetchAndMergeReviews(
      movieId,
      currentUserId: uid,
    );
    expect(afterDelete, isEmpty);
    expect(remoteDb.bucket(movieId).containsKey(uid), isFalse);
  });

  test(
    'community fetch merges other users reviews while scoping pending sync per user',
    () async {
      const movieId = 'tt1375666';

      // User A saves offline
      remoteDb.isOnline = false;
      await repository.saveReview(
        movieId: movieId,
        userId: 'user-a',
        authorName: 'alice',
        verdict: ReviewVerdict.best,
        comment: 'Mind-bending.',
      );

      // User B already has a review in Firestore
      remoteDb.isOnline = true;
      await remoteDb.upsertReview(
        ReviewRecord(
          id: ReviewRecord.composeId(movieId, 'user-b'),
          movieId: movieId,
          userId: 'user-b',
          authorName: 'bob',
          verdict: ReviewVerdict.good,
          comment: 'Solid thriller.',
          createdAt: DateTime.utc(2026, 4, 1),
          updatedAt: DateTime.utc(2026, 4, 1),
          syncStatus: ReviewSyncStatus.synced,
        ),
      );

      // User B fetches reviews: User A's pending review must NOT be pushed by User B,
      // and both reviews remain visible locally without losing User A's pending item.
      final list = await repository.fetchAndMergeReviews(
        movieId,
        currentUserId: 'user-b',
      );
      expect(list.map((r) => r.userId).toSet(), {'user-a', 'user-b'});
      expect(remoteDb.bucket(movieId).containsKey('user-a'), isFalse);
    },
  );

  test(
    'syncUserReviewsFromCloud restores user reviews on new device / re-login',
    () async {
      const uid = 'user-restore';
      await remoteDb.upsertReview(
        ReviewRecord(
          id: ReviewRecord.composeId('tt1375666', uid),
          movieId: 'tt1375666',
          userId: uid,
          authorName: 'alex',
          verdict: ReviewVerdict.best,
          comment: 'Great watch.',
          createdAt: DateTime.utc(2026, 5, 1),
          updatedAt: DateTime.utc(2026, 5, 1),
          syncStatus: ReviewSyncStatus.synced,
        ),
      );

      expect(await repository.getLocalReviewsByUser(uid), isEmpty);

      final restored = await repository.syncUserReviewsFromCloud(uid);
      expect(restored.length, 1);
      expect(restored.first.movieId, 'tt1375666');
      expect(restored.first.comment, 'Great watch.');
    },
  );
}
