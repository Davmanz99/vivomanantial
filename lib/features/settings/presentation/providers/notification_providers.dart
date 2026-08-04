import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../daily_verse/domain/entities/daily_verse.dart';
import '../../../daily_verse/presentation/providers/daily_verse_providers.dart';
import '../../domain/entities/notification_preference.dart';
import 'settings_providers.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(FlutterLocalNotificationsPlugin());
});

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsController, NotificationPreference>(
  NotificationSettingsController.new,
);

class NotificationSettingsController extends Notifier<NotificationPreference> {
  @override
  NotificationPreference build() => ref.watch(settingsRepositoryProvider).loadNotifications();

  /// Turns the reminder on or off. Returns `false` when the reader declined
  /// the system permission, so the caller can leave the switch off and
  /// explain rather than silently pretend it worked.
  Future<bool> setEnabled(bool enabled) async {
    if (!enabled) {
      _persist(state.copyWith(dailyVerseEnabled: false));
      await ref.read(notificationServiceProvider).cancelDailyVerse();
      return true;
    }

    final service = ref.read(notificationServiceProvider);
    await service.initialize();
    if (!await service.requestPermission()) return false;

    _persist(state.copyWith(dailyVerseEnabled: true));
    await _reschedule();
    return true;
  }

  Future<void> setTime(int hour, int minute) async {
    _persist(state.copyWith(hour: hour, minute: minute));
    if (state.dailyVerseEnabled) await _reschedule();
  }

  /// Tops up the rolling window of scheduled reminders. Called on every app
  /// start, which is what keeps the queue from running dry — see
  /// [NotificationService.scheduledDays].
  Future<void> refreshSchedule() async {
    if (!state.dailyVerseEnabled) return;
    await _reschedule();
  }

  Future<void> _reschedule() async {
    final verses = await ref.read(allDailyVersesProvider.future);
    if (verses.isEmpty) return;

    await ref.read(notificationServiceProvider).scheduleDailyVerse(
          hour: state.hour,
          minute: state.minute,
          verseForDate: (date) => _notificationBody(verses, date),
        );
  }

  /// Mirrors `todayVerseProvider`'s rotation so the reminder always names the
  /// same verse the home screen will show that morning.
  String _notificationBody(List<DailyVerse> verses, DateTime date) {
    final verse = verses[dayOfYearIndex(date, verses.length)];
    return '“${verse.text}”\n— ${verse.reference}';
  }

  void _persist(NotificationPreference preference) {
    state = preference;
    ref.read(settingsRepositoryProvider).saveNotifications(preference);
  }
}
