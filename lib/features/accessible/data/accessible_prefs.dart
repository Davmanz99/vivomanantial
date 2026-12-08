import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _enabledKey = 'accessible_mode_enabled';
const _sizeKey = 'accessible_mode_size';
const _contrastKey = 'accessible_mode_contrast';

/// The three colour schemes on offer. All of them are flat, two-colour and
/// far above WCAG AAA (7:1): low vision needs contrast first and anything
/// decorative — tints, shadows, gradients — only gets in the way.
enum AccessibleContrast {
  yellowOnBlack(
    'Amarillo sobre negro',
    background: Colors.black,
    text: Colors.white,
    accent: Color(0xFFFFE000),
    onAccent: Colors.black,
  ),
  blackOnWhite(
    'Negro sobre blanco',
    background: Colors.white,
    text: Colors.black,
    accent: Color(0xFF0B1F8F),
    onAccent: Colors.white,
  ),
  whiteOnBlue(
    'Blanco sobre azul',
    background: Color(0xFF001A57),
    text: Colors.white,
    accent: Colors.white,
    onAccent: Color(0xFF001A57),
  );

  const AccessibleContrast(
    this.label, {
    required this.background,
    required this.text,
    required this.accent,
    required this.onAccent,
  });

  final String label;
  final Color background;
  final Color text;

  /// Fill of every button and of the selected item.
  final Color accent;
  final Color onAccent;
}

/// Everything the large-print mode remembers between launches.
class AccessiblePreference {
  const AccessiblePreference({
    required this.enabled,
    required this.size,
    required this.contrast,
  });

  static const minSize = 0.8;
  static const maxSize = 1.6;

  final bool enabled;

  /// Multiplier on top of the size the screen already gets — see
  /// `AccessibleStyle`, which grows everything with the tablet.
  final double size;

  final AccessibleContrast contrast;

  AccessiblePreference copyWith({
    bool? enabled,
    double? size,
    AccessibleContrast? contrast,
  }) {
    return AccessiblePreference(
      enabled: enabled ?? this.enabled,
      size: size ?? this.size,
      contrast: contrast ?? this.contrast,
    );
  }
}

class AccessiblePrefsLocalDataSource {
  AccessiblePrefsLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  AccessiblePreference load() {
    final contrastName = _prefs.getString(_contrastKey);
    return AccessiblePreference(
      enabled: _prefs.getBool(_enabledKey) ?? false,
      size: (_prefs.getDouble(_sizeKey) ?? 1.0)
          .clamp(AccessiblePreference.minSize, AccessiblePreference.maxSize),
      contrast: AccessibleContrast.values.firstWhere(
        (contrast) => contrast.name == contrastName,
        orElse: () => AccessibleContrast.yellowOnBlack,
      ),
    );
  }

  Future<void> save(AccessiblePreference preference) async {
    await _prefs.setBool(_enabledKey, preference.enabled);
    await _prefs.setDouble(_sizeKey, preference.size);
    await _prefs.setString(_contrastKey, preference.contrast.name);
  }
}
