import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../sync/domain/sync_record.dart';
import '../../../sync/record_sync.dart';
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

/// The colour and light/dark choice follow the account to every device.
/// Text size and zoom don't: they depend on the screen — the tablet set up
/// in large print must not shrink because the phone is set to normal.
class ThemeSettingsController extends Notifier<ThemePreference> with SyncedRecords {
  static const _syncKey = 'theme';

  @override
  String get syncKind => 'settings';

  @override
  ThemePreference build() {
    watchAccount();
    return ref.watch(settingsRepositoryProvider).load();
  }

  void setPalette(AppPalette palette) {
    state = state.copyWith(palette: palette);
    ref.read(settingsRepositoryProvider).save(state);
    syncChanged(upserts: {_syncKey: _themeJson(state)});
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    ref.read(settingsRepositoryProvider).save(state);
    syncChanged(upserts: {_syncKey: _themeJson(state)});
  }

  static Map<String, dynamic> _themeJson(ThemePreference preference) => {
        'palette': preference.palette.name,
        'themeMode': preference.themeMode.name,
      };

  @override
  Map<String, LocalRecord> syncSnapshot() {
    final tracked = recordSync.isTracked(_syncKey);
    final isDefault = state.palette == ThemePreference.defaults.palette &&
        state.themeMode == ThemePreference.defaults.themeMode;
    // Untouched defaults are not a choice: never sent, so they can't
    // overwrite a colour picked on another device.
    if (!tracked && isDefault) return const {};
    return {
      // Picked before syncing existed: dated just after the defaults another
      // device may have sent, so a real choice beats them, while anything
      // chosen since syncing existed still beats it.
      _syncKey: LocalRecord(_themeJson(state), legacyChoiceTime),
    };
  }

  @override
  void syncApply(Map<String, Map<String, dynamic>> live) {
    final json = live[_syncKey];
    if (json == null) return;
    AppPalette? palette;
    for (final candidate in AppPalette.values) {
      if (candidate.name == json['palette']) palette = candidate;
    }
    ThemeMode? mode;
    for (final candidate in ThemeMode.values) {
      if (candidate.name == json['themeMode']) mode = candidate;
    }
    state = state.copyWith(palette: palette, themeMode: mode);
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
