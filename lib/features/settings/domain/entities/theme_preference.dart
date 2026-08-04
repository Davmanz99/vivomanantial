import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// The user's chosen appearance: which seed palette, which brightness mode
/// (light/dark/follow system), and a global text scale multiplier.
class ThemePreference {
  const ThemePreference({
    required this.palette,
    required this.themeMode,
    required this.fontScale,
  });

  static const defaults = ThemePreference(
    palette: AppPalette.blue,
    themeMode: ThemeMode.system,
    fontScale: 1.0,
  );

  final AppPalette palette;
  final ThemeMode themeMode;
  final double fontScale;

  ThemePreference copyWith({AppPalette? palette, ThemeMode? themeMode, double? fontScale}) {
    return ThemePreference(
      palette: palette ?? this.palette,
      themeMode: themeMode ?? this.themeMode,
      fontScale: fontScale ?? this.fontScale,
    );
  }
}
