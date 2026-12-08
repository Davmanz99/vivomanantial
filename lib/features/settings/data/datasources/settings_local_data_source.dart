import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_palette.dart';

const _paletteKey = 'theme_palette';
const _themeModeKey = 'theme_mode';
const _fontScaleKey = 'font_scale';
const _zoomKey = 'ui_zoom';
const _dailyVerseEnabledKey = 'daily_verse_notification_enabled';
const _dailyVerseHourKey = 'daily_verse_notification_hour';
const _dailyVerseMinuteKey = 'daily_verse_notification_minute';

/// Thin wrapper around [SharedPreferences] so the repository (and the rest
/// of the app) never touches the platform storage API directly.
class SettingsLocalDataSource {
  SettingsLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  AppPalette? readPalette() {
    final name = _prefs.getString(_paletteKey);
    for (final palette in AppPalette.values) {
      if (palette.name == name) return palette;
    }
    return null;
  }

  Future<void> writePalette(AppPalette palette) => _prefs.setString(_paletteKey, palette.name);

  String? readThemeModeName() => _prefs.getString(_themeModeKey);

  Future<void> writeThemeModeName(String name) => _prefs.setString(_themeModeKey, name);

  double? readFontScale() => _prefs.getDouble(_fontScaleKey);

  Future<void> writeFontScale(double scale) => _prefs.setDouble(_fontScaleKey, scale);

  double? readZoom() => _prefs.getDouble(_zoomKey);

  Future<void> writeZoom(double zoom) => _prefs.setDouble(_zoomKey, zoom);

  bool? readDailyVerseEnabled() => _prefs.getBool(_dailyVerseEnabledKey);

  int? readDailyVerseHour() => _prefs.getInt(_dailyVerseHourKey);

  int? readDailyVerseMinute() => _prefs.getInt(_dailyVerseMinuteKey);

  Future<void> writeDailyVerseNotification({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    await _prefs.setBool(_dailyVerseEnabledKey, enabled);
    await _prefs.setInt(_dailyVerseHourKey, hour);
    await _prefs.setInt(_dailyVerseMinuteKey, minute);
  }
}
