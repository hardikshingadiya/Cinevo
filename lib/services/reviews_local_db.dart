import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/review_record.dart';

abstract class ReviewsLocalDataSource {
  Future<void> init();
  Future<List<ReviewRecord>> getReviewsForMovie(String movieId);
  Future<List<ReviewRecord>> getReviewsByUser(String userId);
  Future<List<ReviewRecord>> getPendingForUser(String userId);
  Future<ReviewRecord?> getById(String id);
  Future<void> upsert(ReviewRecord record);
  Future<void> hardDelete(String id);
  Future<void> replaceSyncedReviewsForMovie(
    String movieId,
    List<ReviewRecord> cloudReviews,
  );
}

class SqliteReviewsDb implements ReviewsLocalDataSource {
  static const String _dbName = 'cinevo_reviews.db';
  static const int _dbVersion = 1;
  static const String _tableName = 'reviews';

  Database? _db;

  Future<Database> get _database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    await init();
    return _db!;
  }

  @override
  Future<void> init() async {
    if (_db != null && _db!.isOpen) return;

    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);

    _db = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id TEXT PRIMARY KEY,
            movie_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            author_name TEXT NOT NULL,
            verdict TEXT NOT NULL,
            comment TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            sync_status TEXT NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_reviews_movie_id ON $_tableName (movie_id)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Future schema migrations go here.
      },
    );
  }

  @override
  Future<List<ReviewRecord>> getReviewsForMovie(String movieId) async {
    final db = await _database;
    final rows = await db.query(
      _tableName,
      where: 'movie_id = ? AND is_deleted = 0',
      whereArgs: [movieId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(ReviewRecord.fromSqliteMap).toList();
  }

  @override
  Future<List<ReviewRecord>> getReviewsByUser(String userId) async {
    final db = await _database;
    final rows = await db.query(
      _tableName,
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(ReviewRecord.fromSqliteMap).toList();
  }

  @override
  Future<List<ReviewRecord>> getPendingForUser(String userId) async {
    final db = await _database;
    final rows = await db.query(
      _tableName,
      where: 'user_id = ? AND sync_status != ?',
      whereArgs: [userId, ReviewSyncStatus.synced.name],
    );
    return rows.map(ReviewRecord.fromSqliteMap).toList();
  }

  @override
  Future<ReviewRecord?> getById(String id) async {
    final db = await _database;
    final rows = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ReviewRecord.fromSqliteMap(rows.first);
  }

  @override
  Future<void> upsert(ReviewRecord record) async {
    final db = await _database;
    await db.insert(
      _tableName,
      record.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> hardDelete(String id) async {
    final db = await _database;
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> replaceSyncedReviewsForMovie(
    String movieId,
    List<ReviewRecord> cloudReviews,
  ) async {
    final db = await _database;
    await db.transaction((txn) async {
      // Remove stale synced rows for this movie while preserving pending local rows.
      await txn.delete(
        _tableName,
        where: 'movie_id = ? AND sync_status = ?',
        whereArgs: [movieId, ReviewSyncStatus.synced.name],
      );

      final pendingRows = await txn.query(
        _tableName,
        columns: ['id'],
        where: 'movie_id = ? AND sync_status != ?',
        whereArgs: [movieId, ReviewSyncStatus.synced.name],
      );
      final pendingIds = pendingRows.map((r) => r['id'] as String).toSet();

      for (final cloud in cloudReviews) {
        if (pendingIds.contains(cloud.id)) {
          continue;
        }
        await txn.insert(
          _tableName,
          cloud.copyWith(
            syncStatus: ReviewSyncStatus.synced,
            isDeleted: false,
          ).toSqliteMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
