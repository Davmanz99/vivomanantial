import 'package:flutter/material.dart';

/// Builds the app's Material 3 themes from a single seed color, so every
/// screen (already themed via `AppBar`/`Card`/`ElevatedButton` defaults
/// instead of hardcoded colors) automatically follows whichever palette the
/// user picks in Settings.
abstract final class AppTheme {
  /// Corner radius shared by cards, list rows and icon tiles. Kept in one
  /// place so the whole app rounds consistently.
  static const double radius = 16;

  /// Tighter radius for the smaller pieces — icon tiles, buttons, badges.
  static const double radiusSmall = 12;

  /// Serif stack used for scripture and hymn lyrics, which read better in a
  /// book-like face than in the UI sans. Resolved by the platform, so it
  /// costs no bundled font asset.
  static const List<String> scriptureFontFallback = ['serif', 'Georgia', 'Times New Roman'];

  /// The page background: a faintly tinted surface that lets white cards
  /// stand out without needing shadows.
  static Color pageBackground(ColorScheme scheme) => scheme.brightness == Brightness.light
      ? scheme.surfaceContainerLow
      : scheme.surface;

  /// The card/panel fill, one step lighter (or, in dark mode, one step
  /// brighter) than [pageBackground] so panels read as raised.
  static Color panelBackground(ColorScheme scheme) => scheme.brightness == Brightness.light
      ? scheme.surfaceContainerLowest
      : scheme.surfaceContainerHigh;

  static ThemeData light(Color seed) => _themeFor(seed, Brightness.light);

  static ThemeData dark(Color seed) => _themeFor(seed, Brightness.dark);

  static ThemeData _themeFor(Color seed, Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    final background = pageBackground(colorScheme);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: colorScheme.primary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: colorScheme.primary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: colorScheme.primary),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: panelBackground(colorScheme),
        margin: EdgeInsets.zero,
        shape: shape.copyWith(
          side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      listTileTheme: ListTileThemeData(shape: shape),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panelBackground(colorScheme),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: colorScheme.primary),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
        side: BorderSide.none,
      ),
    );
  }
}
