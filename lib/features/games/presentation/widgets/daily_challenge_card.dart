import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/icon_tile.dart';
import '../../domain/entities/game_mode.dart';
import '../providers/game_providers.dart';

/// Today's ten questions, as one tappable card.
///
/// Shown both on the home screen and at the top of the games hub: it is the
/// one thing in the app that expires at midnight, so it has to be reachable
/// without first navigating into the games section — that trip is exactly
/// where a daily habit gets lost.
///
/// Reads its own state instead of taking it as arguments, so both callers
/// can drop it in without wiring up the profile.
class DailyChallengeCard extends ConsumerWidget {
  const DailyChallengeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final profile = ref.watch(gameProfileProvider);
    final played = profile.hasPlayedDailyChallenge(ref.watch(todayKeyProvider));
    final score = profile.dailyChallengeScore;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Replayable after it's done, but only the first run of the day is
        // recorded — the point is to come back tomorrow, not to farm it.
        onTap: () => context.push('${GameMode.trivia.route}?diario=1'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              IconTile(
                icon: played ? Icons.task_alt : Icons.today_outlined,
                color: played ? colorScheme.tertiary : colorScheme.primary,
                size: 48,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reto del día',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      played
                          ? 'Completado hoy con $score puntos. Vuelve mañana por diez preguntas nuevas.'
                          : 'Diez preguntas distintas cada día, iguales para todos.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, size: 20, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
