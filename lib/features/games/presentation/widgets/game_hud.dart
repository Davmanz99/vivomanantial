import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// A small labelled figure — score, streak, lives, question number. Used in
/// the game header and in the summary so the same numbers look the same
/// wherever they appear.
class StatPill extends StatelessWidget {
  const StatPill({
    required this.icon,
    required this.label,
    this.color,
    this.emphasised = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color? color;

  /// Fills the pill instead of tinting it — for the one figure that matters
  /// most on the screen.
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tint = color ?? colorScheme.primary;
    final foreground = emphasised ? colorScheme.onPrimary : tint;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: emphasised ? tint : tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 6),
          // Flexible so that at the enlarged sizes a long label ("12 por
          // resolver") wraps inside the pill instead of running off screen.
          Flexible(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// The header every timed game shares: the figures on one line and the clock
/// as a bar underneath, which turns amber and then red as the time runs out.
class GameHud extends StatelessWidget {
  const GameHud({
    required this.secondsLeft,
    required this.totalSeconds,
    this.leading = const [],
    this.trailing = const [],
    super.key,
  });

  final int secondsLeft;
  final int totalSeconds;
  final List<Widget> leading;
  final List<Widget> trailing;

  static String formatSeconds(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final minutes = seconds ~/ 60;
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fraction = totalSeconds == 0 ? 0.0 : (secondsLeft / totalSeconds).clamp(0.0, 1.0);

    // Thresholds rather than a gradient: the colour is a warning, and a
    // warning should be legible at a glance, not interpolated.
    final Color clockColor;
    if (fraction > 0.5) {
      clockColor = colorScheme.primary;
    } else if (fraction > 0.2) {
      clockColor = Colors.orange.shade700;
    } else {
      clockColor = colorScheme.error;
    }

    return Column(
      children: [
        // A Wrap rather than a Row with a Spacer: at the enlarged app sizes
        // the pills don't fit on one line, and the trailing ones drop below
        // instead of running off the screen.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatPill(
                  icon: Icons.timer_outlined,
                  label: formatSeconds(secondsLeft),
                  color: clockColor,
                ),
                ...leading,
              ],
            ),
            if (trailing.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: trailing),
          ],
        ),
        const SizedBox(height: 12),
        // Drawn by hand rather than with `LinearProgressIndicator`, which
        // jumps a whole second's worth on every tick; an animated width makes
        // the clock read as running rather than as counting.
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Container(
                  height: 8,
                  width: constraints.maxWidth,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.linear,
                  height: 8,
                  width: constraints.maxWidth * fraction,
                  color: clockColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
