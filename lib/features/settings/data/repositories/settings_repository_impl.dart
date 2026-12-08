import 'package:flutter/material.dart';

import '../../domain/entities/notification_preference.dart';
import '../../domain/entities/theme_preference.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_local_data_source.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._dataSource);

  final SettingsLocalDataSource _dataSource;

  @override
  ThemePreference load() {
    final palette = _dataSource.readPalette() ?? ThemePreference.defaults.palette;
    final themeMode = _parseThemeMode(_dataSource.readThemeModeName());
    // Clamped because an older build could store values past the slider's
    // ends, and a Slider handed a value outside its range throws — which
    // took down the whole settings screen.
    final fontScale = (_dataSource.readFontScale() ?? ThemePreference.defaults.fontScale)
        .clamp(ThemePreference.minFontScale, ThemePreference.maxFontScale);
    final zoom = (_dataSource.readZoom() ?? ThemePreference.defaults.zoom)
        .clamp(ThemePreference.minZoom, ThemePreference.maxZoom);
    return ThemePreference(
      palette: palette,
      themeMode: themeMode,
      fontScale: fontScale,
      zoom: zoom,
    );
  }

  @override
  Future<void> save(ThemePreference preference) async {
    await _dataSource.writePalette(preference.palette);
    await _dataSource.writeThemeModeName(preference.themeMode.name);
    await _dataSource.writeFontScale(preference.fontScale);
    await _dataSource.writeZoom(preference.zoom);
  }

  @override
  NotificationPreference loadNotifications() {
    const defaults = NotificationPreference.defaults;
    return NotificationPreference(
      dailyVerseEnabled: _dataSource.readDailyVerseEnabled() ?? defaults.dailyVerseEnabled,
      hour: _dataSource.readDailyVerseHour() ?? defaults.hour,
      minute: _dataSource.readDailyVerseMinute() ?? defaults.minute,
    );
  }

  @override
  Future<void> saveNotifications(NotificationPreference preference) {
    return _dataSource.writeDailyVerseNotification(
      enabled: preference.dailyVerseEnabled,
      hour: preference.hour,
      minute: preference.minute,
    );
  }

  ThemeMode _parseThemeMode(String? name) {
    for (final mode in ThemeMode.values) {
      if (mode.name == name) return mode;
    }
    return ThemePreference.defaults.themeMode;
  }
}
