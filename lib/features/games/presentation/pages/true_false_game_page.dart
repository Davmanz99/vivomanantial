import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../domain/entities/game_mode.dart';
import '../providers/true_false_controller.dart';
import '../widgets/answer_option_tile.dart';
import '../widgets/game_hud.dart';
import '../widgets/game_summary_view.dart';
import '../widgets/leave_game_guard.dart';
import '../../../../shared/widgets/scroll_away_header.dart';
import '../widgets/adaptive_game_layout.dart';

/// Verdadero o Falso: one minute, one statement at a time, and three seconds
/// off the clock for every mistake.
class TrueFalseGamePage extends ConsumerWidget {
  const TrueFalseGamePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trueFalseControllerProvider);
    final controller = ref.read(trueFalseControllerProvider.notifier);
    final round = state.valueOrNull;
    final inProgress = round != null && !round.finished;

    return Scaffold(
      appBar: AppBar(
        leading: GameBackButton(guarded: inProgress),
        title: Text(GameMode.trueFalse.title),
      ),
      body: LeaveGameGuard(
        enabled: inProgress,
        child: AsyncValueView(
          value: state,
          onRetry: () => ref.invalidate(trueFalseControllerProvider),
          data: (context, round) {
            if (round.finished) {
              return GameSummaryView(
                mode: GameMode.trueFalse,
                summary: round.summary,
                onPlayAgain: controller.restart,
              );
            }

            return AdaptiveGameLayout(
              top: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: GameHud(
                  secondsLeft: round.secondsLeft,
                  totalSeconds: trueFalseRoundSeconds,
                  leading: [
                    if (round.streak > 1)
                      StatPill(
                        icon: Icons.local_fire_department,
                        label: '×${round.streak}',
                        color: Colors.orange.shade700,
                      ),
                  ],
                  trailing: [
                    StatPill(
                      icon: Icons.check_circle_outline,
                      label: '${round.correctCount}',
                      color: gameCorrectColor(context),
                    ),
                    StatPill(
                      icon: Icons.stars_rounded,
                      label: '${round.score}',
                      emphasised: true,
                    ),
                  ],
                ),
              ),
              middle: (scrollsWhole) => scrollsWhole
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                      child: _StatementCard(round: round),
                    )
                  : FillOrScroll(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                      child: _StatementCard(round: round),
                    ),
              bottom: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _VerdictButton(
                        label: 'Verdadero',
                        icon: Icons.check_rounded,
                        tint: gameCorrectColor(context),
                        onPressed: round.revealed ? null : () => controller.answer(true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _VerdictButton(
                        label: 'Falso',
                        icon: Icons.close_rounded,
                        tint: gameWrongColor(context),
                        onPressed: round.revealed ? null : () => controller.answer(false),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatementCard extends StatelessWidget {
  const _StatementCard({required this.round});

  final TrueFalseState round;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statement = round.current;
    final tint = round.lastCorrect ? gameCorrectColor(context) : gameWrongColor(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color:
            round.revealed ? tint.withValues(alpha: 0.12) : AppTheme.panelBackground(colorScheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
          color: round.revealed ? tint : colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: round.revealed ? 1.8 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            statement.statement,
            style: TextStyle(
              fontSize: 20,
              height: 1.45,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: colorScheme.onSurface,
            ),
          ),
          if (round.revealed) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  round.lastCorrect ? Icons.check_circle : Icons.cancel,
                  size: 20,
                  color: tint,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    round.lastCorrect
                        ? '¡Correcto!'
                        : 'Era ${statement.isTrue ? 'verdadero' : 'falso'}',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tint),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // The verse itself waits for the summary: this screen advances on
            // its own in about a second, which is no time to read scripture.
            Text(
              statement.explanation,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (statement.reference != null) ...[
              const SizedBox(height: 6),
              Text(
                statement.reference!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _VerdictButton extends StatelessWidget {
  const _VerdictButton({
    required this.label,
    required this.icon,
    required this.tint,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color tint;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      style: FilledButton.styleFrom(
        backgroundColor: tint,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(64),
      ),
    );
  }
}
