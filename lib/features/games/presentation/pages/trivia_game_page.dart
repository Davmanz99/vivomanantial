import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../domain/entities/game_mode.dart';
import '../../domain/entities/quiz_question.dart';
import '../providers/game_providers.dart';
import '../providers/trivia_controller.dart';
import '../widgets/answer_option_tile.dart';
import '../widgets/game_hud.dart';
import '../widgets/game_summary_view.dart';
import '../widgets/leave_game_guard.dart';
import '../widgets/reveal_bar.dart';
import '../widgets/adaptive_game_layout.dart';

/// Duelo Bíblico: ten questions, a clock per question, three lifelines and a
/// verse behind every answer.
class TriviaGamePage extends ConsumerStatefulWidget {
  const TriviaGamePage({this.daily = false, super.key});

  /// The daily challenge skips the setup screen — its whole point is that
  /// everyone gets the same ten questions.
  final bool daily;

  @override
  ConsumerState<TriviaGamePage> createState() => _TriviaGamePageState();
}

class _TriviaGamePageState extends ConsumerState<TriviaGamePage> {
  TriviaConfig? _config;

  @override
  Widget build(BuildContext context) {
    final config = widget.daily ? TriviaConfig.daily(ref.watch(dailySeedProvider)) : _config;

    // A round is "in progress" only while it is loaded and unfinished, which
    // is exactly when leaving would throw something away.
    final round = config == null ? null : ref.watch(triviaControllerProvider(config)).valueOrNull;
    final inProgress = round != null && !round.finished;

    return Scaffold(
      appBar: AppBar(
        leading: config == null
            ? const AppBackButton(fallbackLocation: '/games')
            : GameBackButton(guarded: inProgress),
        title: Text(config?.title ?? GameMode.trivia.title),
      ),
      body: LeaveGameGuard(
        enabled: inProgress,
        child: config == null
            ? _SetupView(onStart: (chosen) => setState(() => _config = chosen))
            : _TriviaRound(config: config),
      ),
    );
  }
}

class _SetupView extends StatefulWidget {
  const _SetupView({required this.onStart});

  final void Function(TriviaConfig config) onStart;

  @override
  State<_SetupView> createState() => _SetupViewState();
}

class _SetupViewState extends State<_SetupView> {
  QuizCategory? _category;
  QuizDifficulty? _difficulty;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text(
          GameMode.trivia.description,
          style: TextStyle(fontSize: 14.5, height: 1.5, color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 26),
        _SectionLabel('Tema'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Mezcla'),
              selected: _category == null,
              onSelected: (_) => setState(() => _category = null),
            ),
            for (final category in QuizCategory.values)
              ChoiceChip(
                label: Text(category.label),
                selected: _category == category,
                onSelected: (_) => setState(() => _category = category),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _SectionLabel('Dificultad'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Todas'),
              selected: _difficulty == null,
              onSelected: (_) => setState(() => _difficulty = null),
            ),
            for (final difficulty in QuizDifficulty.values)
              ChoiceChip(
                label: Text('${difficulty.label} · ${difficulty.points} pts'),
                selected: _difficulty == difficulty,
                onSelected: (_) => setState(() => _difficulty = difficulty),
              ),
          ],
        ),
        const SizedBox(height: 32),
        FilledButton.icon(
          onPressed: () => widget.onStart(
            TriviaConfig(category: _category, difficulty: _difficulty),
          ),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Empezar'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.3,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _TriviaRound extends ConsumerWidget {
  const _TriviaRound({required this.config});

  final TriviaConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = triviaControllerProvider(config);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);

    return AsyncValueView(
      value: state,
      onRetry: () => ref.invalidate(provider),
      data: (context, round) {
        if (round.finished) {
          return GameSummaryView(
            mode: GameMode.trivia,
            summary: round.summary,
            onPlayAgain: controller.restart,
          );
        }

        final question = round.currentQuestion;
        final isLast = round.index + 1 >= round.questions.length;
        final gotItRight = round.selected == question.answer;

        return AdaptiveGameLayout(
          top: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: GameHud(
              secondsLeft: round.secondsLeft,
              totalSeconds: triviaSecondsPerQuestion,
              leading: [
                StatPill(
                  icon: Icons.help_outline,
                  label: '${round.index + 1}/${round.questions.length}',
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
              trailing: [
                if (round.streak > 1)
                  StatPill(
                    icon: Icons.local_fire_department,
                    label: '×${round.streak}',
                    color: Colors.orange.shade700,
                  ),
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
              _QuestionBlock(round: round),
              const SizedBox(height: 20),
              for (final option in round.currentOptions) ...[
                AnswerOptionTile(
                  label: option,
                  state: _stateOf(option, round),
                  onTap: round.revealed || round.hiddenOptions.contains(option)
                      ? null
                      : () => controller.answer(option),
                ),
                const SizedBox(height: 10),
              ],
              if (!round.revealed) ...[
                const SizedBox(height: 8),
                _Lifelines(round: round, controller: controller),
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
                      : (round.selected == null ? 'Se acabó el tiempo' : 'Incorrecto'),
                  gained: round.lastGain,
                  reference: question.reference,
                  explanation: question.explanation,
                  actionLabel: isLast ? 'Ver resultados' : 'Siguiente',
                  onAction: controller.next,
                ),
        );
      },
    );
  }

  AnswerOptionState _stateOf(String option, TriviaState round) {
    if (round.hiddenOptions.contains(option)) return AnswerOptionState.removed;
    if (!round.revealed) return AnswerOptionState.idle;
    if (option == round.currentQuestion.answer) return AnswerOptionState.correct;
    if (option == round.selected) return AnswerOptionState.wrong;
    return AnswerOptionState.muted;
  }
}

class _QuestionBlock extends StatelessWidget {
  const _QuestionBlock({required this.round});

  final TriviaState round;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final question = round.currentQuestion;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wraps rather than overflowing when the app is set to a large size.
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            CategoryTagChip(label: question.category.label, color: colorScheme.secondary),
            CategoryTagChip(label: question.difficulty.label, color: colorScheme.tertiary),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          question.question,
          style: TextStyle(
            fontSize: 21,
            height: 1.35,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: colorScheme.onSurface,
          ),
        ),
        if (round.hintShown) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colorScheme.tertiary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline, size: 18, color: colorScheme.tertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    triviaHint(question),
                    style: TextStyle(fontSize: 13.5, color: colorScheme.onSurface),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A small tinted label, like [CategoryTag] in the shared widgets but sized
/// for the tighter game header.
class CategoryTagChip extends StatelessWidget {
  const CategoryTagChip({required this.label, required this.color, super.key});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
          color: color,
        ),
      ),
    );
  }
}

class _Lifelines extends StatelessWidget {
  const _Lifelines({required this.round, required this.controller});

  final TriviaState round;
  final TriviaController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _LifelineButton(
            icon: Icons.filter_2_outlined,
            label: '50/50',
            used: round.fiftyUsed,
            onPressed: controller.useFiftyFifty,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _LifelineButton(
            icon: Icons.lightbulb_outline,
            label: 'Pista',
            used: round.hintUsed,
            onPressed: controller.useHint,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _LifelineButton(
            icon: Icons.skip_next_outlined,
            label: 'Pasar',
            used: round.skipUsed,
            onPressed: controller.skip,
          ),
        ),
      ],
    );
  }
}

class _LifelineButton extends StatelessWidget {
  const _LifelineButton({
    required this.icon,
    required this.label,
    required this.used,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool used;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: used ? null : onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 13)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
