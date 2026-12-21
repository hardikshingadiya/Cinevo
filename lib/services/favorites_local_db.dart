import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/favorite_record.dart';

abstract class FavoritesLocalDataSource {
  Future<void> init();
  Future<List<FavoriteRecord>> getActiveFavorites();
  Future<List<FavoriteRecord>> getAllIncludingDeleted();
  Future<FavoriteRecord?> getById(String movieId);
  Future<void> upsert(FavoriteRecord record);
  Future<void> hardDelete(String movieId);
  Future<void> clearAll();
}

class SqliteFavoritesDb implements FavoritesLocalDataSource {
  static const String _dbName = 'cinevo_favorites.db';
  static const int _dbVersion = 1;
  static const String _tableName = 'favorites';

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
            movie_id TEXT PRIMARY KEY,
            added_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            sync_status TEXT NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Future schema migrations go here.
      },
    );
  }

  @override
  Future<List<FavoriteRecord>> getActiveFavorites() async {
    final db = await _database;
    final rows = await db.query(
      _tableName,
      where: 'is_deleted = 0',
      orderBy: 'added_at DESC',
    );
    return rows.map(FavoriteRecord.fromSqliteMap).toList();
  }

  @override
  Future<List<FavoriteRecord>> getAllIncludingDeleted() async {
    final db = await _database;
    final rows = await db.query(_tableName);
    return rows.map(FavoriteRecord.fromSqliteMap).toList();
  }

  @override
  Future<FavoriteRecord?> getById(String movieId) async {
    final db = await _database;
    final rows = await db.query(
      _tableName,
      where: 'movie_id = ?',
      whereArgs: [movieId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FavoriteRecord.fromSqliteMap(rows.first);
  }

  @override
  Future<void> upsert(FavoriteRecord record) async {
    final db = await _database;
    await db.insert(
      _tableName,
      record.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> hardDelete(String movieId) async {
    final db = await _database;
    await db.delete(
      _tableName,
      where: 'movie_id = ?',
      whereArgs: [movieId],
    );
  }

  @override
  Future<void> clearAll() async {
    final db = await _database;
    await db.delete(_tableName);
  }
}
