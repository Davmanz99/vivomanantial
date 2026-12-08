import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../domain/entities/game_mode.dart';
import '../providers/verse_gap_controller.dart';
import '../widgets/answer_option_tile.dart';
import '../widgets/game_hud.dart';
import '../widgets/game_summary_view.dart';
import '../widgets/leave_game_guard.dart';
import '../widgets/reveal_bar.dart';
import '../widgets/adaptive_game_layout.dart';

/// Versículo Perdido: a real verse with one word missing.
class VerseGapGamePage extends ConsumerWidget {
  const VerseGapGamePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(verseGapControllerProvider);
    final controller = ref.read(verseGapControllerProvider.notifier);
    final round = state.valueOrNull;
    final inProgress = round != null && !round.finished;

    return Scaffold(
      appBar: AppBar(
        leading: GameBackButton(guarded: inProgress),
        title: Text(GameMode.verseGap.title),
      ),
      body: LeaveGameGuard(
        enabled: inProgress,
        child: AsyncValueView(
          value: state,
          onRetry: () => ref.invalidate(verseGapControllerProvider),
          data: (context, round) {
            if (round.finished) {
              return GameSummaryView(
                mode: GameMode.verseGap,
                summary: round.summary,
                onPlayAgain: controller.restart,
              );
            }

            final question = round.current;
            final isLast = round.index + 1 >= round.questions.length;
            final gotItRight = round.selected == question.answer;

            return AdaptiveGameLayout(
              top: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: GameHud(
                  secondsLeft: round.secondsLeft,
                  totalSeconds: verseGapSecondsPerItem,
                  leading: [
                    StatPill(
                      icon: Icons.format_quote,
                      label: '${round.index + 1}/${round.questions.length}',
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                  trailing: [
                    StatPill(
                      icon: Icons.stars_rounded,
                      label: '${round.score}',
                      emphasised: true,
                    ),
                  ],
                ),
              ),
              middle: (scrollsWhole) => AdaptiveGameLayout.list(
                scrollsWhole: scrollsWhole,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                children: [
                  _MaskedVerse(
                    text: question.masked,
                    // The citation is the strongest hint there is, so it
                    // stays hidden until the answer is in.
                    reference: round.revealed ? question.reference : null,
                  ),
                  const SizedBox(height: 22),
                  for (final option in question.options) ...[
                    AnswerOptionTile(
                      label: option,
                      state: _stateOf(option, round),
                      onTap: round.revealed ? null : () => controller.answer(option),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
// Pinned under the play area normally; part of the page's scroll at
// the enlarged sizes, where it can be taller than the space left.
              bottom: !round.revealed
                  ? const SizedBox.shrink()
                  : RevealBar(
                      isCorrect: gotItRight,
                      title: gotItRight
                          ? '¡Correcto!'
                          : (round.selected == null
                              ? 'Se acabó el tiempo'
                              : 'La palabra era "${question.answer}"'),
                      gained: round.lastGain,
                      reference: question.reference,
                      actionLabel: isLast ? 'Ver resultados' : 'Siguiente',
                      onAction: controller.next,
                    ),
            );
          },
        ),
      ),
    );
  }

  AnswerOptionState _stateOf(String option, VerseGapState round) {
    if (!round.revealed) return AnswerOptionState.idle;
    if (option == round.current.answer) return AnswerOptionState.correct;
    if (option == round.selected) return AnswerOptionState.wrong;
    return AnswerOptionState.muted;
  }
}

class _MaskedVerse extends StatelessWidget {
  const _MaskedVerse({required this.text, this.reference});

  final String text;
  final String? reference;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final parts = text.split('______');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(colorScheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: TextStyle(
                fontSize: 19,
                height: 1.65,
                fontFamilyFallback: AppTheme.scriptureFontFallback,
                color: colorScheme.onSurface,
              ),
              children: [
                for (var i = 0; i < parts.length; i++) ...[
                  TextSpan(text: parts[i]),
                  if (i < parts.length - 1)
                    TextSpan(
                      text: '______',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                ],
              ],
            ),
          ),
          if (reference != null) ...[
            const SizedBox(height: 12),
            Text(
              reference!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: colorScheme.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
