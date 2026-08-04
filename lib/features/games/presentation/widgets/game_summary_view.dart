import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/answer_review.dart';
import '../../domain/entities/game_mode.dart';
import '../providers/game_providers.dart';
import 'answer_option_tile.dart';
import 'game_hud.dart';
import 'verse_learning_panel.dart';

/// The end of every round, identical in all five games: what you scored, and
/// then — the part that matters — every question again with its explanation
/// and its verse, wrong ones already open.
class GameSummaryView extends ConsumerWidget {
  const GameSummaryView({
    required this.mode,
    required this.summary,
    required this.onPlayAgain,
    super.key,
  });

  final GameMode mode;
  final GameSummary summary;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final profile = ref.watch(gameProfileProvider);
    final stats = profile.statsFor(mode);
    final isRecord = summary.score >= stats.bestScore && summary.score > 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        _ScoreHeader(score: summary.score, isRecord: isRecord),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatPill(
              icon: Icons.check_circle_outline,
              label: '${summary.correct} de ${summary.total}',
              color: gameCorrectColor(context),
            ),
            StatPill(
              icon: Icons.percent,
              label: '${(summary.accuracy * 100).round()}% de acierto',
              color: colorScheme.secondary,
            ),
            StatPill(
              icon: Icons.auto_awesome,
              label: '+${summary.xp} XP',
              color: colorScheme.tertiary,
            ),
            StatPill(
              icon: Icons.emoji_events_outlined,
              label: 'Récord ${stats.bestScore}',
            ),
            if (profile.dayStreak > 1)
              StatPill(
                icon: Icons.local_fire_department_outlined,
                label: '${profile.dayStreak} días seguidos',
                color: Colors.orange.shade700,
              ),
          ],
        ),
        const SizedBox(height: 26),
        Text(
          'Repasa lo aprendido',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Toca cualquier respuesta para ver el versículo y abrirlo en la Biblia.',
          style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        for (final review in summary.reviews) ...[
          _ReviewCard(review: review),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onPlayAgain,
          icon: const Icon(Icons.refresh),
          label: const Text('Jugar otra vez'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => context.go('/games'),
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: const Text('Volver a Juegos'),
        ),
      ],
    );
  }
}

class _ScoreHeader extends StatelessWidget {
  const _ScoreHeader({required this.score, required this.isRecord});

  final int score;
  final bool isRecord;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        children: [
          Text(
            isRecord ? '¡Nueva mejor marca!' : 'Ronda terminada',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$score',
            style: TextStyle(
              fontSize: 52,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'puntos',
            style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final AnswerReview review;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tint = review.isCorrect ? gameCorrectColor(context) : gameWrongColor(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        // The default expansion tile draws its own dividers, which fight the
        // card's border.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          // What you got wrong is what you came to review, so it opens itself.
          initiallyExpanded: !review.isCorrect,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Icon(
            review.isCorrect ? Icons.check_circle : Icons.cancel,
            color: tint,
          ),
          title: Text(
            review.prompt,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              review.isCorrect
                  ? review.correctAnswer
                  : '${review.wasSkipped ? 'Sin responder' : review.givenAnswer} · '
                      'Era: ${review.correctAnswer}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tint),
            ),
          ),
          children: [
            VerseLearningPanel(
              reference: review.reference,
              explanation: review.explanation,
            ),
          ],
        ),
      ),
    );
  }
}
