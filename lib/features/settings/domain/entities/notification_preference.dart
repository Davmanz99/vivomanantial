/// Whether the daily verse reminder is on, and at what time of day.
///
/// Off by default and never enabled implicitly: a devotional app that starts
/// notifying without being asked is the fastest way to get uninstalled.
class NotificationPreference {
  const NotificationPreference({
    required this.dailyVerseEnabled,
    required this.hour,
    required this.minute,
  });

  static const defaults = NotificationPreference(
    dailyVerseEnabled: false,
    // Early enough to be a morning devotional, late enough not to wake
    // anyone — the hour the reader can change is the point, this is only
    // where the picker starts.
    hour: 8,
    minute: 0,
  );

  final bool dailyVerseEnabled;
  final int hour;
  final int minute;

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  NotificationPreference copyWith({bool? dailyVerseEnabled, int? hour, int? minute}) {
    return NotificationPreference(
      dailyVerseEnabled: dailyVerseEnabled ?? this.dailyVerseEnabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }
}
