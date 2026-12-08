import 'package:flutter/material.dart';

import '../../data/accessible_prefs.dart';

/// Sizes and colours of the large-print mode, derived from the screen.
///
/// Everything is a multiple of [unit], which grows with the device's
/// shortest side: a phone gets text around 30 dp, a 10" tablet around twice
/// that. Sizing from the screen rather than from fixed numbers is what keeps
/// the type "absurdly large" on the tablet without overflowing on a phone,
/// and the reader's own size choice multiplies on top.
@immutable
class AccessibleStyle {
  const AccessibleStyle({required this.unit, required this.contrast});

  factory AccessibleStyle.from(Size screen, AccessiblePreference preference) {
    final base = (screen.shortestSide / 400).clamp(1.0, 2.2);
    return AccessibleStyle(unit: base * preference.size, contrast: preference.contrast);
  }

  final double unit;
  final AccessibleContrast contrast;

  Color get background => contrast.background;
  Color get text => contrast.text;
  Color get accent => contrast.accent;
  Color get onAccent => contrast.onAccent;

  /// Scripture, lyrics and every other paragraph meant to be read.
  double get reading => 30 * unit;
  double get title => 34 * unit;
  double get label => 30 * unit;
  double get small => 22 * unit;
  double get icon => 44 * unit;

  /// The smallest a tappable thing gets — several times the 48 dp minimum,
  /// so an imprecise tap still lands.
  double get buttonHeight => 96 * unit;
  double get gutter => 16 * unit;
  double get gap => 14 * unit;
  double get radius => 18 * unit;
  double get border => 3 * unit;

  /// Wide, solid strokes read better than thin ones at any size; w600 is
  /// the heaviest weight that still keeps letters open.
  TextStyle readingStyle() => TextStyle(
        fontSize: reading,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: text,
      );

  TextStyle titleStyle() => TextStyle(
        fontSize: title,
        height: 1.15,
        fontWeight: FontWeight.w900,
        color: text,
      );

  static AccessibleStyle of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AccessibleStyleScope>();
    assert(scope != null, 'No AccessibleStyleScope above this widget');
    return scope!.style;
  }

  ThemeData toTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: ThemeData.estimateBrightnessForColor(background),
    ).copyWith(
      primary: accent,
      onPrimary: onAccent,
      surface: background,
      onSurface: text,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      // A fat, always-visible thumb: on a long chapter it is the only
      // indication of where on the page you are, and a thin one vanishes.
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(true),
        thickness: WidgetStatePropertyAll(10 * unit),
        radius: Radius.circular(5 * unit),
        thumbColor: WidgetStatePropertyAll(accent),
      ),
      splashFactory: InkRipple.splashFactory,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AccessibleStyle && other.unit == unit && other.contrast == contrast;

  @override
  int get hashCode => Object.hash(unit, contrast);
}

class AccessibleStyleScope extends InheritedWidget {
  const AccessibleStyleScope({super.key, required this.style, required super.child});

  final AccessibleStyle style;

  @override
  bool updateShouldNotify(AccessibleStyleScope oldWidget) => style != oldWidget.style;
}
