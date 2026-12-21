import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../screens/details/movie_details_screen.dart';
import '../screens/search/smart_search_screen.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int _weekendWatchlistId = 1001;
  static const int _weeklyDiscoveryId = 1002;
  static const int _offlineSyncId = 1003;

  static const String _channelId = 'cinevo_reminders';
  static const String _channelName = 'Cinevo Reminders';
  static const String _channelDesc =
      'Watchlist reminders, review nudges, and sync updates';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool watchlistRemindersEnabled = true;
  bool discoveryRemindersEnabled = true;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    await _requestPermissions();
    _initialized = true;
  }

  Future<void> _requestPermissions() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
  }

  NotificationDetails _details() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const darwinDetails = DarwinNotificationDetails();
    return const NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload ?? '';
    if (payload.startsWith('movie:')) {
      final imdbId = payload.substring('movie:'.length);
      if (imdbId.isNotEmpty) {
        Get.to(() => MovieDetailsScreen(imdbId: imdbId));
      }
    } else if (payload == 'screen:smart_search') {
      Get.to(() => const SmartSearchScreen());
    }
  }

  int _movieNotificationId(String movieId) {
    return 2000 + (movieId.hashCode & 0x7FFFF);
  }

  /// 1. One-shot nudge 24h after adding a favourite (only if not yet reviewed).
  Future<void> scheduleUnreviewedFavoriteNudge({
    required String movieId,
    required String movieTitle,
    required bool alreadyReviewed,
  }) async {
    if (kIsWeb || !_initialized || !watchlistRemindersEnabled) return;
    if (alreadyReviewed) return;

    final scheduledAt = tz.TZDateTime.now(tz.local).add(
      const Duration(hours: 24),
    );

    await _plugin.zonedSchedule(
      _movieNotificationId(movieId),
      'Watched $movieTitle?',
      'Share your verdict in Cinevo.',
      scheduledAt,
      _details(),
      payload: 'movie:$movieId',
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Cancels the per-movie nudge when removed from favourites or reviewed.
  Future<void> cancelMovieNudge(String movieId) async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(_movieNotificationId(movieId));
  }

  /// 2. Weekend Watchlist Reminder (Friday 8:00 PM) — only when Favorites > 0.
  Future<void> syncWeekendWatchlistReminder(int favoritesCount) async {
    if (kIsWeb || !_initialized) return;

    if (!watchlistRemindersEnabled || favoritesCount <= 0) {
      await _plugin.cancel(_weekendWatchlistId);
      return;
    }

    final nextFriday = _nextWeekdayTime(DateTime.friday, 20, 0);
    final label = favoritesCount == 1
        ? 'You have 1 saved movie in Favorites.'
        : 'You have $favoritesCount saved movies in Favorites.';

    await _plugin.zonedSchedule(
      _weekendWatchlistId,
      'Movie night?',
      label,
      nextFriday,
      _details(),
      payload: 'tab:favorites',
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  /// 3. Weekly AI Discovery Prompt (Sunday 7:00 PM).
  Future<void> syncWeeklyDiscoveryReminder() async {
    if (kIsWeb || !_initialized) return;

    if (!discoveryRemindersEnabled) {
      await _plugin.cancel(_weeklyDiscoveryId);
      return;
    }

    final nextSunday = _nextWeekdayTime(DateTime.sunday, 19, 0);

    await _plugin.zonedSchedule(
      _weeklyDiscoveryId,
      'Not sure what to watch?',
      'Describe your mood in Smart Search for instant picks.',
      nextSunday,
      _details(),
      payload: 'screen:smart_search',
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  /// 4. Offline Sync Completed (shown only when pending items actually synced).
  Future<void> showOfflineSyncCompleted(int syncedCount) async {
    if (kIsWeb || !_initialized || syncedCount <= 0) return;

    final msg = syncedCount == 1
        ? '1 offline change has been synced to your account.'
        : '$syncedCount offline changes have been synced to your account.';

    await _plugin.show(
      _offlineSyncId,
      'Cinevo Synced',
      msg,
      _details(),
    );
  }

  /// Immediate sample notification for testing on a real device.
  Future<void> showTestNotification() async {
    if (kIsWeb || !_initialized) return;

    await _plugin.show(
      9999,
      'Cinevo Notifications Active',
      'Watchlist and review reminders will appear even when the app is closed.',
      _details(),
    );
  }

  tz.TZDateTime _nextWeekdayTime(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
