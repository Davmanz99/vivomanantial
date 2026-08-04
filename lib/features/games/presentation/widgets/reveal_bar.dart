import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import 'answer_option_tile.dart';
import 'verse_learning_panel.dart';

/// The panel that drops in after an answer: the verdict, the explanation, the
/// verse it comes from, and the button to move on.
///
/// Pinned to the bottom rather than appended to the page so the reveal is
/// always where the thumb already is, and capped at just over half the screen
/// so a long verse scrolls inside it instead of pushing the button away.
class RevealBar extends StatelessWidget {
  const RevealBar({
    required this.isCorrect,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    this.gained = 0,
    this.reference,
    this.explanation,
    super.key,
  });

  final bool isCorrect;
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  /// Points won, shown as "+150" next to the verdict.
  final int gained;

  final String? reference;
  final String? explanation;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tint = isCorrect ? gameCorrectColor(context) : gameWrongColor(context);

    return Material(
      color: AppTheme.panelBackground(colorScheme),
      elevation: 12,
      shadowColor: Colors.black26,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.58,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(isCorrect ? Icons.check_circle : Icons.cancel, color: tint, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: tint,
                        ),
                      ),
                    ),
                    if (gained > 0)
                      Text(
                        '+$gained',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: tint,
                        ),
                      ),
                  ],
                ),
                if (reference != null || (explanation != null && explanation!.isNotEmpty)) ...[
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: VerseLearningPanel(
                        reference: reference,
                        explanation: explanation,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  child: Text(actionLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
