import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../utils/app_colors.dart';

class ThemeController extends GetxController {
  static const String _dbName = 'cinevo_settings.db';
  static const String _tableName = 'app_settings';
  static const String _themeKey = 'theme_mode';

  final Rx<AppThemeMode> mode = AppThemeMode.dark.obs;
  Database? _db;

  ThemeData get materialTheme {
    final isDark = mode.value == AppThemeMode.dark;
    final base = isDark ? ThemeData.dark() : ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        surface: AppColors.surface,
        onPrimary: AppColors.onPrimary,
        onSurface: AppColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
    );
  }

  Future<void> init() async {
    if (kIsWeb) {
      AppColors.setMode(mode.value);
      return;
    }

    try {
      final dbPath = await getDatabasesPath();
      _db = await openDatabase(
        p.join(dbPath, _dbName),
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE $_tableName (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
      );

      final rows = await _db!.query(
        _tableName,
        where: 'key = ?',
        whereArgs: [_themeKey],
        limit: 1,
      );

      if (rows.isNotEmpty) {
        final saved = AppThemeMode.fromKey(rows.first['value'] as String?);
        mode.value = saved;
        AppColors.setMode(saved);
      }
    } catch (_) {
      AppColors.setMode(mode.value);
    }
  }

  Future<void> setTheme(AppThemeMode newMode) async {
    if (mode.value == newMode) return;

    mode.value = newMode;
    AppColors.setMode(newMode);

    if (_db != null && _db!.isOpen) {
      try {
        await _db!.insert(
          _tableName,
          {'key': _themeKey, 'value': newMode.name},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } catch (_) {
        // Ignore persistence errors; in-memory theme still updates.
      }
    }

    Get.forceAppUpdate();
  }
}
