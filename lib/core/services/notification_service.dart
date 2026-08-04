import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Schedules the daily verse reminder.
///
/// The app's content is generated locally from the calendar date, so this
/// needs no server and no push infrastructure — the reminder is as offline
/// as the rest of the app.
class NotificationService {
  NotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const _channelId = 'daily_verse';
  static const _channelName = 'Versículo del día';
  static const _channelDescription = 'Un recordatorio diario con el versículo del día.';

  /// Ids reserved for the rolling window of scheduled reminders. Kept in a
  /// fixed range so [cancelDailyVerse] can clear them without touching
  /// anything else the app might schedule later.
  static const _baseId = 1000;

  /// Whether the platform can post local notifications at all.
  ///
  /// `flutter_local_notifications` has no web implementation, so on web every
  /// call would throw `MissingPluginException`. Guarding here (rather than at
  /// each call site) keeps the reminder simply absent on web instead of
  /// broken, which matters while reviewing the app in a browser.
  static bool get isSupported => !kIsWeb;

  /// How many days ahead reminders are queued.
  ///
  /// Android has no "repeat daily with different text" primitive, so each day
  /// is scheduled individually and the window is topped up every time the app
  /// starts. A reader who doesn't open the app for two weeks stops being
  /// reminded — by then the reminder was not what was keeping them anyway.
  static const scheduledDays = 14;

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || !isSupported) return;

    tz_data.initializeTimeZones();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        // Asked for explicitly when the reader turns the reminder on, not
        // on first launch, so the prompt arrives with its reason visible.
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _plugin.initialize(settings);
    _initialized = true;
  }

  /// Asks the platform for permission to post notifications. Returns whether
  /// it was granted — the caller leaves the setting off if it wasn't, so the
  /// switch never claims a reminder that cannot fire.
  Future<bool> requestPermission() async {
    if (!isSupported) return false;

    final android =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }

    final ios =
        _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }

    return false;
  }

  Future<void> cancelDailyVerse() async {
    if (!isSupported) return;

    for (var day = 0; day < scheduledDays; day++) {
      await _plugin.cancel(_baseId + day);
    }
  }

  /// Queues the next [scheduledDays] reminders at [hour]:[minute], each one
  /// carrying the verse that day will actually show.
  ///
  /// [verseForDate] returns the body text for a given day; it is passed in so
  /// this service stays unaware of where the verses come from.
  Future<void> scheduleDailyVerse({
    required int hour,
    required int minute,
    required String Function(DateTime date) verseForDate,
  }) async {
    if (!isSupported) return;

    await initialize();
    await cancelDailyVerse();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        // The verse is longer than one line; without this it is truncated
        // to the point of being pointless.
        styleInformation: BigTextStyleInformation(''),
      ),
      iOS: DarwinNotificationDetails(),
    );

    // `tz.local` stays UTC unless `setLocalLocation` is called, and resolving
    // the device's IANA zone name would mean another plugin. Building each
    // reminder as a plain `DateTime` — which Dart resolves against the OS
    // timezone, daylight saving included — and handing `zonedSchedule` the
    // resulting instant sidesteps that: the alarm lands on the reader's wall
    // clock whatever `tz.local` happens to be.
    final now = DateTime.now();

    for (var day = 0; day < scheduledDays; day++) {
      // Advancing the day component (rather than adding 24h) keeps the
      // wall-clock hour fixed across a daylight saving change.
      final wallClock = DateTime(now.year, now.month, now.day + day, hour, minute);
      // Today's time may already have passed; start from tomorrow instead of
      // firing immediately the moment the switch is turned on.
      if (wallClock.isBefore(now)) continue;

      try {
        await _plugin.zonedSchedule(
          _baseId + day,
          _channelName,
          verseForDate(DateTime(wallClock.year, wallClock.month, wallClock.day)),
          tz.TZDateTime.from(wallClock, tz.local),
          details,
          // Inexact on purpose: a devotional reminder does not need an exact
          // alarm, and asking for one triggers a restricted permission
          // prompt on Android 14+ that most readers would decline.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } on Exception catch (error) {
        // One failed day should not abort the whole window.
        debugPrint('No se pudo programar el recordatorio del día $day: $error');
      }
    }
  }
}
