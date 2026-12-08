import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/accessible_prefs.dart';

final accessiblePrefsProvider = Provider<AccessiblePrefsLocalDataSource>((ref) {
  return AccessiblePrefsLocalDataSource(ref.watch(sharedPreferencesProvider));
});

final accessiblePreferenceProvider =
    NotifierProvider<AccessiblePreferenceController, AccessiblePreference>(
  AccessiblePreferenceController.new,
);

class AccessiblePreferenceController extends Notifier<AccessiblePreference> {
  @override
  AccessiblePreference build() => ref.watch(accessiblePrefsProvider).load();

  void setEnabled(bool enabled) => _update(state.copyWith(enabled: enabled));

  void setContrast(AccessibleContrast contrast) => _update(state.copyWith(contrast: contrast));

  void bigger() => _setSize(state.size + 0.1);

  void smaller() => _setSize(state.size - 0.1);

  bool get canGrow => state.size < AccessiblePreference.maxSize;

  bool get canShrink => state.size > AccessiblePreference.minSize;

  void _setSize(double size) {
    // Rounded so ten taps up and ten down land exactly where they started.
    final clamped =
        (size.clamp(AccessiblePreference.minSize, AccessiblePreference.maxSize) * 10).round() / 10;
    if (clamped == state.size) return;
    _update(state.copyWith(size: clamped));
  }

  void _update(AccessiblePreference next) {
    state = next;
    ref.read(accessiblePrefsProvider).save(next);
  }
}
