import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review_record.dart';

abstract class ReviewsRemoteDataSource {
  Future<List<ReviewRecord>> fetchReviews(String movieId, {int limit = 25});
  Future<List<ReviewRecord>> fetchUserReviews(String uid);
  Future<void> upsertReview(ReviewRecord record);
  Future<void> deleteReview(String movieId, String userId);
}

class FirestoreReviewsDb implements ReviewsRemoteDataSource {
  FirestoreReviewsDb({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _movieReviewsRef(String movieId) {
    return _firestore.collection('movies').doc(movieId).collection('reviews');
  }

  CollectionReference<Map<String, dynamic>> _userReviewsRef(String uid) {
    return _firestore.collection('users').doc(uid).collection('reviews');
  }

  @override
  Future<List<ReviewRecord>> fetchReviews(
    String movieId, {
    int limit = 25,
  }) async {
    final snapshot = await _movieReviewsRef(movieId)
        .orderBy('updatedAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => _fromDocData(doc.data(), doc.id, fallbackMovieId: movieId))
        .toList();
  }

  @override
  Future<List<ReviewRecord>> fetchUserReviews(String uid) async {
    // 1. Primary source: users/{uid}/reviews (no composite index needed).
    final userSnap = await _userReviewsRef(uid).get();
    final Map<String, ReviewRecord> byMovie = {};

    for (final doc in userSnap.docs) {
      final record = _fromDocData(doc.data(), doc.id, fallbackUserId: uid);
      byMovie[record.movieId] = record;
    }

    // 2. Legacy recovery: if older reviews exist only under movies/*/reviews/{uid},
    //    try collectionGroup and backfill into users/{uid}/reviews/{movieId}.
    if (byMovie.isEmpty) {
      try {
        final groupSnap = await _firestore
            .collectionGroup('reviews')
            .where('userId', isEqualTo: uid)
            .get();
        for (final doc in groupSnap.docs) {
          final record = _fromDocData(doc.data(), doc.id, fallbackUserId: uid);
          if (record.movieId.isNotEmpty) {
            byMovie[record.movieId] = record;
            await _userReviewsRef(uid)
                .doc(record.movieId)
                .set(_toPayload(record));
          }
        }
      } catch (_) {
        // Collection group index may not exist; fallback below checks favorites.
      }

      if (byMovie.isEmpty) {
        try {
          final favSnap = await _firestore
              .collection('users')
              .doc(uid)
              .collection('favorites')
              .get();
          for (final favDoc in favSnap.docs) {
            final movieId = favDoc.id;
            final reviewDoc = await _movieReviewsRef(movieId).doc(uid).get();
            if (reviewDoc.exists && reviewDoc.data() != null) {
              final record = _fromDocData(
                reviewDoc.data()!,
                reviewDoc.id,
                fallbackMovieId: movieId,
                fallbackUserId: uid,
              );
              byMovie[record.movieId] = record;
              await _userReviewsRef(uid)
                  .doc(record.movieId)
                  .set(_toPayload(record));
            }
          }
        } catch (_) {
          // Ignore fallback errors.
        }
      }
    }

    final list = byMovie.values.toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Map<String, dynamic> _toPayload(ReviewRecord record) {
    return {
      'movieId': record.movieId,
      'userId': record.userId,
      'authorName': record.authorName,
      'verdict': record.verdict.name,
      'comment': record.comment,
      'createdAt': Timestamp.fromDate(record.createdAt.toUtc()),
      'updatedAt': Timestamp.fromDate(record.updatedAt.toUtc()),
    };
  }

  ReviewRecord _fromDocData(
    Map<String, dynamic> data,
    String docId, {
    String? fallbackMovieId,
    String? fallbackUserId,
  }) {
    final createdTs = data['createdAt'];
    final updatedTs = data['updatedAt'];

    final DateTime createdAt = createdTs is Timestamp
        ? createdTs.toDate().toUtc()
        : DateTime.now().toUtc();
    final DateTime updatedAt = updatedTs is Timestamp
        ? updatedTs.toDate().toUtc()
        : createdAt;

    final userId =
        (data['userId'] as String?) ?? fallbackUserId ?? docId;
    final resolvedMovieId =
        (data['movieId'] as String?) ?? fallbackMovieId ?? docId;

    return ReviewRecord(
      id: ReviewRecord.composeId(resolvedMovieId, userId),
      movieId: resolvedMovieId,
      userId: userId,
      authorName: (data['authorName'] as String?) ?? 'Cinevo User',
      verdict: ReviewVerdict.fromKey(data['verdict'] as String?),
      comment: (data['comment'] as String?) ?? '',
      createdAt: createdAt,
      updatedAt: updatedAt,
      syncStatus: ReviewSyncStatus.synced,
      isDeleted: false,
    );
  }

  @override
  Future<void> upsertReview(ReviewRecord record) async {
    final payload = _toPayload(record);
    final batch = _firestore.batch();
    batch.set(_movieReviewsRef(record.movieId).doc(record.userId), payload);
    batch.set(_userReviewsRef(record.userId).doc(record.movieId), payload);
    await batch.commit();
  }

  @override
  Future<void> deleteReview(String movieId, String userId) async {
    final batch = _firestore.batch();
    batch.delete(_movieReviewsRef(movieId).doc(userId));
    batch.delete(_userReviewsRef(userId).doc(movieId));
    await batch.commit();
  }
}
