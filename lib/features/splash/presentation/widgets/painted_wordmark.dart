import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// The app's name filling in with white as [progress] runs from 0 to 1, as if
/// a brush were being pulled across it.
///
/// Two copies of the same text sit one on top of the other: a faint outline
/// that is visible from the first frame, and the solid white one masked to
/// whatever share of the width has been painted so far. The mask fades out
/// over a short ramp instead of ending in a straight edge, so the stroke lands
/// softly — a hard wipe reads as a loading bar sliding over the letters rather
/// than as the letters themselves being painted.
class PaintedWordmark extends StatelessWidget {
  const PaintedWordmark({
    super.key,
    required this.text,
    required this.progress,
    this.fontSize = 44,
  });

  final String text;

  /// How much of the name has been painted, 0 to 1.
  final double progress;

  final double fontSize;

  /// Width of the soft leading edge, as a fraction of the wordmark's width.
  static const double _feather = 0.09;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.6,
      height: 1.1,
      fontFamilyFallback: AppTheme.scriptureFontFallback,
      // The splash sits above the router, so there is no `Material` in scope
      // and these two fall back to the framework's "you forgot a Material"
      // style — which draws a double yellow underline across the name.
      decoration: TextDecoration.none,
      decorationColor: Colors.transparent,
    );

    // The head of the brush runs slightly past the end so the last letter is
    // fully painted — and not still inside the feather — when progress hits 1.
    final head = progress * (1 + _feather);
    final tail = (head - _feather).clamp(0.0, 1.0);
    final front = head.clamp(0.0, 1.0);

    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          textScaler: TextScaler.noScaling,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = Colors.white.withValues(alpha: 0.3),
          ),
        ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              Colors.white,
              Colors.white,
              Colors.transparent,
              Colors.transparent,
            ],
            stops: [0, tail, front, 1],
          ).createShader(bounds),
          child: Text(
            text,
            textScaler: TextScaler.noScaling,
            style: style.copyWith(
              color: Colors.white,
              shadows: [
                Shadow(color: Colors.white.withValues(alpha: 0.35), blurRadius: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
