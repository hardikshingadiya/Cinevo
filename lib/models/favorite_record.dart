enum FavoriteSyncStatus {
  synced,
  pendingAdd,
  pendingRemove,
}

class FavoriteRecord {
  final String movieId;
  final DateTime addedAt;
  final DateTime updatedAt;
  final FavoriteSyncStatus syncStatus;
  final bool isDeleted;

  const FavoriteRecord({
    required this.movieId,
    required this.addedAt,
    required this.updatedAt,
    this.syncStatus = FavoriteSyncStatus.pendingAdd,
    this.isDeleted = false,
  });

  FavoriteRecord copyWith({
    String? movieId,
    DateTime? addedAt,
    DateTime? updatedAt,
    FavoriteSyncStatus? syncStatus,
    bool? isDeleted,
  }) {
    return FavoriteRecord(
      movieId: movieId ?? this.movieId,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'movie_id': movieId,
      'added_at': addedAt.toUtc().millisecondsSinceEpoch,
      'updated_at': updatedAt.toUtc().millisecondsSinceEpoch,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  factory FavoriteRecord.fromSqliteMap(Map<String, dynamic> map) {
    final statusName = map['sync_status'] as String? ?? 'synced';
    final status = FavoriteSyncStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => FavoriteSyncStatus.synced,
    );

    return FavoriteRecord(
      movieId: map['movie_id'] as String,
      addedAt: DateTime.fromMillisecondsSinceEpoch(
        map['added_at'] as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        map['updated_at'] as int,
        isUtc: true,
      ),
      syncStatus: status,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
    );
  }
}
