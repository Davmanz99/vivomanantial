import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Right and wrong are the two things a player must read instantly, so they
/// get fixed colours instead of following the seeded palette — a "correct"
/// that turns burgundy because of the theme would be worse than useless.
Color gameCorrectColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF4ADE80)
      : const Color(0xFF15803D);
}

Color gameWrongColor(BuildContext context) => Theme.of(context).colorScheme.error;

enum AnswerOptionState {
  /// Not answered yet.
  idle,

  /// The right answer, shown once the question is resolved.
  correct,

  /// What the player picked, and it was wrong.
  wrong,

  /// Removed by the 50/50 lifeline.
  removed,

  /// Resolved, but this option was neither picked nor correct.
  muted,
}

/// One tappable answer. Sized generously on purpose: these are pressed in a
/// hurry, often one-handed.
class AnswerOptionTile extends StatelessWidget {
  const AnswerOptionTile({
    required this.label,
    required this.state,
    required this.onTap,
    super.key,
  });

  final String label;
  final AnswerOptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final Color border;
    final Color background;
    final Color foreground;
    IconData? badge;

    switch (state) {
      case AnswerOptionState.correct:
        final tint = gameCorrectColor(context);
        border = tint;
        background = tint.withValues(alpha: 0.14);
        foreground = tint;
        badge = Icons.check_circle;
      case AnswerOptionState.wrong:
        final tint = gameWrongColor(context);
        border = tint;
        background = tint.withValues(alpha: 0.14);
        foreground = tint;
        badge = Icons.cancel;
      case AnswerOptionState.removed:
        border = Colors.transparent;
        background = colorScheme.surfaceContainerHighest.withValues(alpha: 0.25);
        foreground = colorScheme.onSurfaceVariant.withValues(alpha: 0.35);
        badge = null;
      case AnswerOptionState.muted:
        border = colorScheme.outlineVariant.withValues(alpha: 0.4);
        background = Colors.transparent;
        foreground = colorScheme.onSurfaceVariant;
        badge = null;
      case AnswerOptionState.idle:
        border = colorScheme.outlineVariant;
        background = AppTheme.panelBackground(colorScheme);
        foreground = colorScheme.onSurface;
        badge = null;
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: state == AnswerOptionState.removed ? 0.45 : 1,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: foreground,
                    ),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 10),
                  Icon(badge, size: 22, color: foreground),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
