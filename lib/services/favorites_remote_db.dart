import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/favorite_record.dart';

abstract class FavoritesRemoteDataSource {
  Future<List<FavoriteRecord>> fetchFavorites(String uid);
  Future<void> upsertFavorite(String uid, FavoriteRecord record);
  Future<void> deleteFavorite(String uid, String movieId);
}

class FirestoreFavoritesDb implements FavoritesRemoteDataSource {
  FirestoreFavoritesDb({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _userFavoritesRef(String uid) {
    return _firestore.collection('users').doc(uid).collection('favorites');
  }

  @override
  Future<List<FavoriteRecord>> fetchFavorites(String uid) async {
    final snapshot = await _userFavoritesRef(uid).get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final addedTimestamp = data['addedAt'];
      final updatedTimestamp = data['updatedAt'];

      final DateTime addedAt = addedTimestamp is Timestamp
          ? addedTimestamp.toDate().toUtc()
          : DateTime.now().toUtc();
      final DateTime updatedAt = updatedTimestamp is Timestamp
          ? updatedTimestamp.toDate().toUtc()
          : addedAt;

      return FavoriteRecord(
        movieId: (data['movieId'] as String?) ?? doc.id,
        addedAt: addedAt,
        updatedAt: updatedAt,
        syncStatus: FavoriteSyncStatus.synced,
        isDeleted: false,
      );
    }).toList();
  }

  @override
  Future<void> upsertFavorite(String uid, FavoriteRecord record) async {
    await _userFavoritesRef(uid).doc(record.movieId).set({
      'movieId': record.movieId,
      'addedAt': Timestamp.fromDate(record.addedAt.toUtc()),
      'updatedAt': Timestamp.fromDate(record.updatedAt.toUtc()),
    });
  }

  @override
  Future<void> deleteFavorite(String uid, String movieId) async {
    await _userFavoritesRef(uid).doc(movieId).delete();
  }
}
