import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/game_mode.dart';
import '../providers/book_order_controller.dart';
import '../widgets/answer_option_tile.dart';
import '../widgets/game_hud.dart';
import '../widgets/game_summary_view.dart';
import '../widgets/leave_game_guard.dart';

/// Orden Bíblico: put five books back into the order the Bible has them.
///
/// The only game without a clock — knowing where Habacuc sits is a matter of
/// recalling the canon, and hurrying that just turns it into guessing.
class BookOrderGamePage extends ConsumerWidget {
  const BookOrderGamePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final round = ref.watch(bookOrderControllerProvider);
    final controller = ref.read(bookOrderControllerProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: GameBackButton(guarded: !round.finished),
        title: Text(GameMode.bookOrder.title),
      ),
      body: LeaveGameGuard(
        enabled: !round.finished,
        child: round.finished
            ? GameSummaryView(
                mode: GameMode.bookOrder,
                summary: round.summary,
                onPlayAgain: controller.restart,
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  // Wraps instead of overflowing at the enlarged app sizes.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatPill(
                            icon: Icons.layers_outlined,
                            label: '${round.setIndex + 1}/${round.sets.length}',
                            color: colorScheme.onSurfaceVariant,
                          ),
                          _Lives(lives: round.lives),
                        ],
                      ),
                      StatPill(
                        icon: Icons.stars_rounded,
                        label: '${round.score}',
                        emphasised: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Toca los libros en el orden en que aparecen en la Biblia.',
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _PlacedSlots(round: round),
                  const SizedBox(height: 22),
                  for (final book in round.currentBoard) ...[
                    _BookTile(
                      book: book,
                      placed: round.isPlaced(book),
                      wrong: round.wrongPick == book,
                      onTap: () => controller.pick(book),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
      ),
    );
  }
}

class _Lives extends StatelessWidget {
  const _Lives({required this.lives});

  final int lives;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < bookOrderLives; i++)
          Padding(
            padding: const EdgeInsets.only(right: 3),
            child: Icon(
              i < lives ? Icons.favorite : Icons.favorite_border,
              size: 19,
              color: gameWrongColor(context),
            ),
          ),
      ],
    );
  }
}

/// The five slots being filled, so the player can see the sequence forming
/// rather than only which books are left.
class _PlacedSlots extends StatelessWidget {
  const _PlacedSlots({required this.round});

  final BookOrderState round;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final placed = round.placedBooks;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < bookOrderBooksPerSet; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: i < placed.length
                  ? gameCorrectColor(context).withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              border: Border.all(
                color: i < placed.length ? gameCorrectColor(context) : colorScheme.outlineVariant,
              ),
            ),
            child: Text(
              i < placed.length ? placed[i] : '${i + 1}.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: i < placed.length ? gameCorrectColor(context) : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.placed,
    required this.wrong,
    required this.onTap,
  });

  final String book;
  final bool placed;
  final bool wrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnswerOptionTile(
      label: book,
      state: wrong
          ? AnswerOptionState.wrong
          : (placed ? AnswerOptionState.removed : AnswerOptionState.idle),
      onTap: placed ? null : onTap,
    );
  }
}
