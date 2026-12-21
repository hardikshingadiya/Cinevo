import 'package:flutter/material.dart';

enum AppThemeMode {
  dark,
  light,
  cool;

  String get label {
    switch (this) {
      case AppThemeMode.dark:
        return 'Dark';
      case AppThemeMode.light:
        return 'Light';
      case AppThemeMode.cool:
        return 'Cool';
    }
  }

  Brightness get brightness {
    switch (this) {
      case AppThemeMode.dark:
        return Brightness.dark;
      case AppThemeMode.light:
      case AppThemeMode.cool:
        return Brightness.light;
    }
  }

  static AppThemeMode fromKey(String? key) {
    return AppThemeMode.values.firstWhere(
      (m) => m.name == key,
      orElse: () => AppThemeMode.dark,
    );
  }
}

class _AppPalette {
  final Color background;
  final Color backgroundDark;
  final Color surface;
  final Color surfaceLight;
  final Color surfaceElevated;
  final Color border;
  final Color primary;
  final Color primaryLight;
  final Color primaryDark;
  final Color primarySoft;
  final Color onPrimary;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textDisabled;
  final Color iconPrimary;
  final Color iconSecondary;
  final Color error;
  final Color success;

  const _AppPalette({
    required this.background,
    required this.backgroundDark,
    required this.surface,
    required this.surfaceLight,
    required this.surfaceElevated,
    required this.border,
    required this.primary,
    required this.primaryLight,
    required this.primaryDark,
    required this.primarySoft,
    required this.onPrimary,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.iconPrimary,
    required this.iconSecondary,
    required this.error,
    required this.success,
  });
}

/// Cinevo dynamic color palette supporting Dark, Light, and Cool themes.
class AppColors {
  AppColors._();

  static const _darkPalette = _AppPalette(
    background: Color(0xFF0D0D0F),
    backgroundDark: Color(0xFF09090B),
    surface: Color(0xFF16161A),
    surfaceLight: Color(0xFF1D1D23),
    surfaceElevated: Color(0xFF222229),
    border: Color(0xFF2A2A32),
    primary: Color(0xFFE5A00D),
    primaryLight: Color(0xFFF3B833),
    primaryDark: Color(0xFFC48608),
    primarySoft: Color(0xFF231D12),
    onPrimary: Color(0xFF0D0D0F),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFA1A1AA),
    textMuted: Color(0xFF71717A),
    textDisabled: Color(0xFF52525B),
    iconPrimary: Color(0xFFF5F5F7),
    iconSecondary: Color(0xFFA1A1AA),
    error: Color(0xFFFF5C6C),
    success: Color(0xFF45D483),
  );

  static const _lightPalette = _AppPalette(
    background: Color(0xFFFAF8F5),
    backgroundDark: Color(0xFFF2EFE9),
    surface: Color(0xFFFFFFFF),
    surfaceLight: Color(0xFFF5F1EA),
    surfaceElevated: Color(0xFFEDE8DF),
    border: Color(0xFFE0D9CD),
    primary: Color(0xFFC97A00),
    primaryLight: Color(0xFFE59400),
    primaryDark: Color(0xFF9E5E00),
    primarySoft: Color(0xFFFDF3E1),
    onPrimary: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF181613),
    textSecondary: Color(0xFF5E584F),
    textMuted: Color(0xFF8B8478),
    textDisabled: Color(0xFFB4ADA0),
    iconPrimary: Color(0xFF181613),
    iconSecondary: Color(0xFF5E584F),
    error: Color(0xFFD93848),
    success: Color(0xFF1F9D55),
  );

  static const _coolPalette = _AppPalette(
    background: Color(0xFFF4F8FB),
    backgroundDark: Color(0xFFEBF2F7),
    surface: Color(0xFFFFFFFF),
    surfaceLight: Color(0xFFEDF4F8),
    surfaceElevated: Color(0xFFE3EDF4),
    border: Color(0xFFD0DEE8),
    primary: Color(0xFF0284C7),
    primaryLight: Color(0xFF0EA5E9),
    primaryDark: Color(0xFF0369A1),
    primarySoft: Color(0xFFE0F2FE),
    onPrimary: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    textDisabled: Color(0xFF94A3B8),
    iconPrimary: Color(0xFF0F172A),
    iconSecondary: Color(0xFF475569),
    error: Color(0xFFE11D48),
    success: Color(0xFF059669),
  );

  static AppThemeMode _currentMode = AppThemeMode.dark;
  static AppThemeMode get currentMode => _currentMode;

  static void setMode(AppThemeMode mode) {
    _currentMode = mode;
  }

  static _AppPalette get _palette {
    switch (_currentMode) {
      case AppThemeMode.dark:
        return _darkPalette;
      case AppThemeMode.light:
        return _lightPalette;
      case AppThemeMode.cool:
        return _coolPalette;
    }
  }

  // BACKGROUNDS
  static Color get background => _palette.background;
  static Color get backgroundDark => _palette.backgroundDark;

  // SURFACES / CARDS
  static Color get surface => _palette.surface;
  static Color get surfaceLight => _palette.surfaceLight;
  static Color get surfaceElevated => _palette.surfaceElevated;
  static Color get border => _palette.border;

  // BRAND ACCENT
  static Color get primary => _palette.primary;
  static Color get primaryLight => _palette.primaryLight;
  static Color get primaryDark => _palette.primaryDark;
  static Color get primarySoft => _palette.primarySoft;
  static Color get onPrimary => _palette.onPrimary;

  // TEXT
  static Color get textPrimary => _palette.textPrimary;
  static Color get textSecondary => _palette.textSecondary;
  static Color get textMuted => _palette.textMuted;
  static Color get textDisabled => _palette.textDisabled;

  // ICONS
  static Color get iconPrimary => _palette.iconPrimary;
  static Color get iconSecondary => _palette.iconSecondary;

  // MOVIE / RATING COLORS
  static const Color rating = Color(0xFFFFC400);
  static const Color red_notification_favorite = Color(0xFFFF454F);

  // GENRE / CATEGORY ACCENTS
  static const Color action = Color(0xFFFF4B3E);
  static const Color adventure = Color(0xFF35D49A);
  static const Color comedy = Color(0xFFFFC400);
  static const Color drama = Color(0xFFE95CDA);
  static const Color sciFi = Color(0xFF5865F2);

  // STATUS COLORS
  static Color get success => _palette.success;
  static Color get error => _palette.error;

  // OVERLAYS
  static const Color imageOverlay = Color(0x99000000);
  static const Color transparent = Colors.transparent;
}
