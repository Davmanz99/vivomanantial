import '../entities/notification_preference.dart';
import '../entities/theme_preference.dart';

abstract class SettingsRepository {
  /// Reads the persisted preference, or [ThemePreference.defaults] if none
  /// was saved yet.
  ThemePreference load();

  Future<void> save(ThemePreference preference);

  /// Reads the reminder settings, or [NotificationPreference.defaults] —
  /// which is off — if the reader has never been asked.
  NotificationPreference loadNotifications();

  Future<void> saveNotifications(NotificationPreference preference);
}
