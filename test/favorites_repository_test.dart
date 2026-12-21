import 'package:cinevo/models/favorite_record.dart';
import 'package:cinevo/repositories/favorites_repository.dart';
import 'package:cinevo/services/favorites_local_db.dart';
import 'package:cinevo/services/favorites_remote_db.dart';
import 'package:flutter_test/flutter_test.dart';

class InMemoryLocalFavoritesDb implements FavoritesLocalDataSource {
  final Map<String, FavoriteRecord> _rows = {};

  @override
  Future<void> init() async {}

  @override
  Future<List<FavoriteRecord>> getActiveFavorites() async {
    final active = _rows.values.where((r) => !r.isDeleted).toList();
    active.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return active;
  }

  @override
  Future<List<FavoriteRecord>> getAllIncludingDeleted() async {
    return _rows.values.toList();
  }

  @override
  Future<FavoriteRecord?> getById(String movieId) async {
    return _rows[movieId];
  }

  @override
  Future<void> upsert(FavoriteRecord record) async {
    _rows[record.movieId] = record;
  }

  @override
  Future<void> hardDelete(String movieId) async {
    _rows.remove(movieId);
  }

  @override
  Future<void> clearAll() async {
    _rows.clear();
  }
}

class FakeRemoteFavoritesDb implements FavoritesRemoteDataSource {
  final Map<String, Map<String, FavoriteRecord>> _storeByUser = {};
  bool isOnline = true;

  Map<String, FavoriteRecord> userBucket(String uid) {
    return _storeByUser.putIfAbsent(uid, () => {});
  }

  @override
  Future<List<FavoriteRecord>> fetchFavorites(String uid) async {
    if (!isOnline) {
      throw Exception('Network unavailable');
    }
    return userBucket(uid)
        .values
        .map((r) => r.copyWith(syncStatus: FavoriteSyncStatus.synced))
        .toList();
  }

  @override
  Future<void> upsertFavorite(String uid, FavoriteRecord record) async {
    if (!isOnline) {
      throw Exception('Network unavailable');
    }
    userBucket(uid)[record.movieId] = record.copyWith(
      syncStatus: FavoriteSyncStatus.synced,
      isDeleted: false,
    );
  }

  @override
  Future<void> deleteFavorite(String uid, String movieId) async {
    if (!isOnline) {
      throw Exception('Network unavailable');
    }
    userBucket(uid).remove(movieId);
  }
}

void main() {
  late InMemoryLocalFavoritesDb localDb;
  late FakeRemoteFavoritesDb remoteDb;
  late FavoritesRepository repository;

  setUp(() async {
    localDb = InMemoryLocalFavoritesDb();
    remoteDb = FakeRemoteFavoritesDb();
    repository = FavoritesRepository(
      localDataSource: localDb,
      remoteDataSource: remoteDb,
    );
    await repository.init();
  });

  test('empty local database returns empty list without error', () async {
    final items = await repository.getLocalFavorites();
    expect(items, isEmpty);
  });

  test('local add and remove update local database immediately', () async {
    await repository.addFavorite('tt0468569');
    var items = await repository.getLocalFavorites();
    expect(items.map((e) => e.movieId), ['tt0468569']);
    expect(items.first.syncStatus, FavoriteSyncStatus.pendingAdd);

    await repository.removeFavorite('tt0468569');
    items = await repository.getLocalFavorites();
    expect(items, isEmpty);
  });

  test(
    'offline pending add & remove retry on sync and removed item is not restored',
    () async {
      const uid = 'user-1';
      // Seed cloud with a movie already saved on another device.
      await remoteDb.upsertFavorite(
        uid,
        FavoriteRecord(
          movieId: 'tt1375666',
          addedAt: DateTime.utc(2026, 1, 1),
          updatedAt: DateTime.utc(2026, 1, 1),
          syncStatus: FavoriteSyncStatus.synced,
        ),
      );

      // Initial online sync pulls tt1375666 locally.
      await repository.syncWithCloud(uid);
      expect(
        (await repository.getLocalFavorites()).map((e) => e.movieId),
        ['tt1375666'],
      );

      // Go offline: remove tt1375666 and add tt0816692.
      remoteDb.isOnline = false;
      await repository.removeFavorite('tt1375666', uid: uid);
      await repository.addFavorite('tt0816692', uid: uid);

      final offlineList = await repository.getLocalFavorites();
      expect(offlineList.map((e) => e.movieId), ['tt0816692']);

      // Cloud still has tt1375666 until we reconnect.
      expect(remoteDb.userBucket(uid).containsKey('tt1375666'), isTrue);

      // Come back online and sync: pending remove must delete from cloud and NOT restore tt1375666.
      remoteDb.isOnline = true;
      final synced = await repository.syncWithCloud(uid);

      expect(synced.map((e) => e.movieId), ['tt0816692']);
      expect(remoteDb.userBucket(uid).containsKey('tt1375666'), isFalse);
      expect(remoteDb.userBucket(uid).containsKey('tt0816692'), isTrue);
    },
  );

  test(
    'sign-in merge combines existing local favorites with cloud favorites',
    () async {
      const uid = 'user-2';
      // User added tt0111161 locally before signing in.
      await repository.addFavorite('tt0111161');

      // Cloud already has tt0068646.
      await remoteDb.upsertFavorite(
        uid,
        FavoriteRecord(
          movieId: 'tt0068646',
          addedAt: DateTime.utc(2026, 2, 1),
          updatedAt: DateTime.utc(2026, 2, 1),
          syncStatus: FavoriteSyncStatus.synced,
        ),
      );

      final merged = await repository.syncWithCloud(uid);
      final mergedIds = merged.map((e) => e.movieId).toSet();

      expect(mergedIds, {'tt0111161', 'tt0068646'});
      expect(
        remoteDb.userBucket(uid).keys.toSet(),
        {'tt0111161', 'tt0068646'},
      );
    },
  );

  test(
    'new-device sync downloads cloud favorites without overwriting with empty local DB',
    () async {
      const uid = 'user-3';
      await remoteDb.upsertFavorite(
        uid,
        FavoriteRecord(
          movieId: 'tt0133093',
          addedAt: DateTime.utc(2026, 3, 1),
          updatedAt: DateTime.utc(2026, 3, 1),
          syncStatus: FavoriteSyncStatus.synced,
        ),
      );

      expect(await repository.getLocalFavorites(), isEmpty);

      final synced = await repository.syncWithCloud(uid);
      expect(synced.map((e) => e.movieId), ['tt0133093']);
      expect(remoteDb.userBucket(uid).containsKey('tt0133093'), isTrue);
    },
  );
}
