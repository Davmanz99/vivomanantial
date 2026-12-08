import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_palette.dart';
import '../../data/datasources/settings_local_data_source.dart';
import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/entities/theme_preference.dart';
import '../../domain/repositories/settings_repository.dart';

/// Overridden in `main()` with the instance obtained from
/// `SharedPreferences.getInstance()` before `runApp` — see that file for why
/// theming must never depend on a `FutureProvider`.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main()');
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(SettingsLocalDataSource(ref.watch(sharedPreferencesProvider)));
});

final themeSettingsProvider =
    NotifierProvider<ThemeSettingsController, ThemePreference>(ThemeSettingsController.new);

class ThemeSettingsController extends Notifier<ThemePreference> {
  @override
  ThemePreference build() => ref.watch(settingsRepositoryProvider).load();

  void setPalette(AppPalette palette) {
    state = state.copyWith(palette: palette);
    ref.read(settingsRepositoryProvider).save(state);
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    ref.read(settingsRepositoryProvider).save(state);
  }

  void setFontScale(double scale) {
    state = state.copyWith(fontScale: scale);
    ref.read(settingsRepositoryProvider).save(state);
  }

  void setZoom(double zoom) {
    state = state.copyWith(zoom: zoom);
    ref.read(settingsRepositoryProvider).save(state);
  }
}
