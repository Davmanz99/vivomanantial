import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../domain/entities/game_mode.dart';
import '../providers/rosco_controller.dart';
import '../widgets/answer_option_tile.dart';
import '../widgets/game_hud.dart';
import '../widgets/game_summary_view.dart';
import '../widgets/leave_game_guard.dart';
import '../widgets/adaptive_game_layout.dart';

/// Rosco Bíblico: the whole alphabet in three minutes, with the option to
/// pass a letter and come back to it.
class RoscoGamePage extends ConsumerStatefulWidget {
  const RoscoGamePage({super.key});

  @override
  ConsumerState<RoscoGamePage> createState() => _RoscoGamePageState();
}

class _RoscoGamePageState extends ConsumerState<RoscoGamePage> {
  final _field = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(RoscoController controller) {
    final text = _field.text;
    if (text.trim().isEmpty) return;
    controller.answer(text);
    _field.clear();
    _focus.requestFocus();
  }

  void _pass(RoscoController controller) {
    controller.pass();
    _field.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(roscoControllerProvider);
    final controller = ref.read(roscoControllerProvider.notifier);
    final round = state.valueOrNull;
    final inProgress = round != null && !round.finished;

    return Scaffold(
      appBar: AppBar(
        leading: GameBackButton(guarded: inProgress),
        title: Text(GameMode.rosco.title),
      ),
      body: LeaveGameGuard(
        enabled: inProgress,
        child: AsyncValueView(
          value: state,
          onRetry: () => ref.invalidate(roscoControllerProvider),
          data: (context, round) {
            if (round.finished) {
              return GameSummaryView(
                mode: GameMode.rosco,
                summary: round.summary,
                onPlayAgain: () {
                  _field.clear();
                  controller.restart();
                },
              );
            }

            return AdaptiveGameLayout(
              top: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: GameHud(
                  secondsLeft: round.secondsLeft,
                  totalSeconds: roscoRoundSeconds,
                  leading: [
                    StatPill(
                      icon: Icons.check_circle_outline,
                      label: '${round.correctCount}',
                      color: gameCorrectColor(context),
                    ),
                  ],
                  trailing: [
                    StatPill(
                      icon: Icons.radio_button_unchecked,
                      label: '${round.remaining} por resolver',
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              middle: (scrollsWhole) => AdaptiveGameLayout.list(
                scrollsWhole: scrollsWhole,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                children: [
                  Center(child: _RoscoRing(round: round)),
                  const SizedBox(height: 18),
                  _ClueCard(clue: round.current.clue, item: round.current.prompt),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _field,
                    focusNode: _focus,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (_) => _submit(controller),
                    decoration: InputDecoration(
                      hintText: 'Escribe tu respuesta',
                      prefixIcon: const Icon(Icons.edit_outlined),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.send_rounded),
                        tooltip: 'Responder',
                        onPressed: () => _submit(controller),
                      ),
                    ),
                  ),
                ],
              ),
              bottom: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pass(controller),
                        icon: const Icon(Icons.fast_forward_rounded, size: 20),
                        label: const Text('Pasapalabra'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _submit(controller),
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: const Text('Responder'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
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

/// The ring itself. Laid out with trigonometry rather than as a grid because
/// the circle *is* the game — it's how a player sees at a glance what is
/// still open and what they passed on.
class _RoscoRing extends StatelessWidget {
  const _RoscoRing({required this.round});

  final RoscoState round;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = min(constraints.maxWidth, 300.0);
        const cell = 30.0;
        final radius = diameter / 2 - cell / 2 - 2;
        final items = round.round.items;

        return SizedBox(
          width: diameter,
          height: diameter,
          child: Stack(
            children: [
              for (var i = 0; i < items.length; i++)
                Builder(builder: (context) {
                  // Starts at the top and runs clockwise, like a clock face.
                  final angle = -pi / 2 + 2 * pi * i / items.length;
                  return Positioned(
                    left: diameter / 2 + radius * cos(angle) - cell / 2,
                    top: diameter / 2 + radius * sin(angle) - cell / 2,
                    child: _LetterCircle(
                      letter: items[i].letter,
                      status: round.statuses[i],
                      isCurrent: i == round.index,
                      size: cell,
                    ),
                  );
                }),
              // Kept inside the ring of letters: at the enlarged app sizes the
              // big letter would otherwise grow past the ring and the box.
              Padding(
                padding: const EdgeInsets.all(cell + 6),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          round.current.letter,
                          style: TextStyle(
                            fontSize: 64,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          round.current.mode.prefix.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LetterCircle extends StatelessWidget {
  const _LetterCircle({
    required this.letter,
    required this.status,
    required this.isCurrent,
    required this.size,
  });

  final String letter;
  final RoscoLetterStatus status;
  final bool isCurrent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final Color background;
    final Color foreground;
    switch (status) {
      case RoscoLetterStatus.correct:
        background = gameCorrectColor(context);
        foreground = Colors.white;
      case RoscoLetterStatus.wrong:
        background = gameWrongColor(context);
        foreground = Colors.white;
      case RoscoLetterStatus.passed:
        background = Colors.orange.shade700;
        foreground = Colors.white;
      case RoscoLetterStatus.pending:
        background = colorScheme.surfaceContainerHighest;
        foreground = colorScheme.onSurfaceVariant;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: isCurrent ? Border.all(color: colorScheme.primary, width: 2.5) : null,
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
  }
}

class _ClueCard extends StatelessWidget {
  const _ClueCard({required this.clue, required this.item});

  final String clue;
  final String item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(colorScheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.split(':').first.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            clue,
            style: TextStyle(
              fontSize: 17,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
