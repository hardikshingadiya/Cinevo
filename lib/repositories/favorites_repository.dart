import '../models/favorite_record.dart';
import '../services/favorites_local_db.dart';
import '../services/favorites_remote_db.dart';

class FavoritesRepository {
  FavoritesRepository({
    FavoritesLocalDataSource? localDataSource,
    FavoritesRemoteDataSource? remoteDataSource,
  })  : _local = localDataSource ?? SqliteFavoritesDb(),
        _remote = remoteDataSource ?? FirestoreFavoritesDb();

  final FavoritesLocalDataSource _local;
  final FavoritesRemoteDataSource _remote;

  Future<void> init() => _local.init();

  Future<List<FavoriteRecord>> getLocalFavorites() {
    return _local.getActiveFavorites();
  }

  Future<void> addFavorite(String movieId, {String? uid}) async {
    final now = DateTime.now().toUtc();
    final existing = await _local.getById(movieId);

    final record = FavoriteRecord(
      movieId: movieId,
      addedAt: (existing != null && !existing.isDeleted)
          ? existing.addedAt
          : now,
      updatedAt: now,
      syncStatus: FavoriteSyncStatus.pendingAdd,
      isDeleted: false,
    );

    // Local-first write so UI updates immediately.
    await _local.upsert(record);

    if (uid == null || uid.isEmpty) return;

    try {
      await _remote.upsertFavorite(uid, record);
      await _local.upsert(
        record.copyWith(syncStatus: FavoriteSyncStatus.synced),
      );
    } catch (_) {
      // Retain pendingAdd locally for retry on next sync.
    }
  }

  Future<void> removeFavorite(String movieId, {String? uid}) async {
    final now = DateTime.now().toUtc();
    final existing = await _local.getById(movieId);

    final tombstone = FavoriteRecord(
      movieId: movieId,
      addedAt: existing?.addedAt ?? now,
      updatedAt: now,
      syncStatus: FavoriteSyncStatus.pendingRemove,
      isDeleted: true,
    );

    // Write tombstone locally so UI hides it and a later cloud pull won't restore it.
    await _local.upsert(tombstone);

    if (uid == null || uid.isEmpty) return;

    try {
      await _remote.deleteFavorite(uid, movieId);
      await _local.hardDelete(movieId);
    } catch (_) {
      // Retain pendingRemove tombstone locally for retry on next sync.
    }
  }

  /// Pushes pending local changes first, then merges cloud favourites into local DB.
  Future<List<FavoriteRecord>> syncWithCloud(String uid) async {
    // 1. Push pending local additions and removals first.
    final localBefore = await _local.getAllIncludingDeleted();
    for (final record in localBefore) {
      if (record.syncStatus == FavoriteSyncStatus.pendingAdd) {
        try {
          await _remote.upsertFavorite(uid, record);
          await _local.upsert(
            record.copyWith(syncStatus: FavoriteSyncStatus.synced),
          );
        } catch (_) {
          // Keep pendingAdd for next retry.
        }
      } else if (record.syncStatus == FavoriteSyncStatus.pendingRemove) {
        try {
          await _remote.deleteFavorite(uid, record.movieId);
          await _local.hardDelete(record.movieId);
        } catch (_) {
          // Keep pendingRemove tombstone so cloud pull won't restore it.
        }
      }
    }

    // 2. Fetch cloud favourites (throws if offline/unavailable so caller can handle).
    final cloudRecords = await _remote.fetchFavorites(uid);
    final cloudById = {for (final r in cloudRecords) r.movieId: r};

    // 3. Merge cloud and local state.
    final localAfterPush = await _local.getAllIncludingDeleted();
    final localById = {for (final r in localAfterPush) r.movieId: r};

    for (final cloud in cloudRecords) {
      final local = localById[cloud.movieId];

      // Never restore an item waiting to be deleted locally.
      if (local != null &&
          local.syncStatus == FavoriteSyncStatus.pendingRemove) {
        continue;
      }

      // Preserve pending local addition if push failed.
      if (local != null &&
          local.syncStatus == FavoriteSyncStatus.pendingAdd) {
        continue;
      }

      await _local.upsert(
        cloud.copyWith(
          syncStatus: FavoriteSyncStatus.synced,
          isDeleted: false,
        ),
      );
    }

    // Remove previously-synced items that were deleted on another device.
    for (final local in localAfterPush) {
      if (local.syncStatus == FavoriteSyncStatus.synced &&
          !cloudById.containsKey(local.movieId)) {
        await _local.hardDelete(local.movieId);
      }
    }

    return _local.getActiveFavorites();
  }
}
