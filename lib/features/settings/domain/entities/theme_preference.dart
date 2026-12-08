import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// The user's chosen appearance: which seed palette, which brightness mode
/// (light/dark/follow system), a global text scale multiplier and a zoom
/// for the whole interface.
class ThemePreference {
  const ThemePreference({
    required this.palette,
    required this.themeMode,
    required this.fontScale,
    this.zoom = 1.0,
  });

  /// The range the text-size slider in Ajustes offers.
  static const minFontScale = 0.8;
  static const maxFontScale = 1.4;

  /// The sizes offered for the whole app.
  static const minZoom = 1.0;
  static const maxZoom = 5.0;

  static const defaults = ThemePreference(
    palette: AppPalette.blue,
    themeMode: ThemeMode.system,
    fontScale: 1.0,
  );

  final AppPalette palette;
  final ThemeMode themeMode;
  final double fontScale;

  /// How many times bigger the whole app is drawn (1 = normal, up to 5), on
  /// top of [fontScale]. See `AppZoom` for how a screen too small to zoom
  /// that far makes up the difference with larger text.
  final double zoom;

  ThemePreference copyWith({
    AppPalette? palette,
    ThemeMode? themeMode,
    double? fontScale,
    double? zoom,
  }) {
    return ThemePreference(
      palette: palette ?? this.palette,
      themeMode: themeMode ?? this.themeMode,
      fontScale: fontScale ?? this.fontScale,
      zoom: zoom ?? this.zoom,
    );
  }
}
