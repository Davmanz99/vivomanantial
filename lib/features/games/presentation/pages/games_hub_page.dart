import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/icon_tile.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../quizzes/presentation/pages/quizzes_page.dart';
import '../../domain/entities/game_mode.dart';
import '../providers/game_providers.dart';
import '../widgets/daily_challenge_card.dart';

/// The icon and tint each game is recognised by. Kept in the presentation
/// layer so [GameMode] stays free of Flutter types.
({IconData icon, Color tint}) _look(GameMode mode, ColorScheme scheme) {
  return switch (mode) {
    GameMode.trivia => (icon: Icons.emoji_events_outlined, tint: scheme.primary),
    GameMode.rosco => (icon: Icons.abc, tint: scheme.tertiary),
    GameMode.verseGap => (icon: Icons.format_quote, tint: scheme.secondary),
    GameMode.trueFalse => (icon: Icons.rule, tint: scheme.primary),
    GameMode.bookOrder => (icon: Icons.reorder, tint: scheme.tertiary),
  };
}

/// The entry point to the games: who the player is, today's challenge, and
/// the five modes with their records.
class GamesHubPage extends ConsumerWidget {
  const GamesHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final profile = ref.watch(gameProfileProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: const Text('Juegos'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const PageHeader(
            eyebrow: 'Juegos',
            title: 'Aprende jugando.',
            subtitle: 'Cada respuesta te lleva al versículo del que sale.',
          ),
          const SizedBox(height: 22),
          const _ProfileCard(),
          const SizedBox(height: 16),
          const DailyChallengeCard(),
          const SizedBox(height: 22),
          const SectionHeading(title: 'En grupo'),
          const SizedBox(height: 10),
          ContentRow(
            leading: IconTile(icon: Icons.qr_code_2, color: colorScheme.secondary),
            title: 'Quiz en vivo',
            subtitle: 'Crea tu quiz y juega con todos escaneando un QR.',
            onTap: () => context.push(QuizzesPage.route),
          ),
          const SizedBox(height: 22),
          const SectionHeading(title: 'Modos de juego'),
          const SizedBox(height: 10),
          for (final mode in GameMode.values) ...[
            Builder(builder: (context) {
              final look = _look(mode, colorScheme);
              final stats = profile.statsFor(mode);

              return ContentRow(
                leading: IconTile(icon: look.icon, color: look.tint),
                title: mode.title,
                subtitle: stats.gamesPlayed == 0
                    ? mode.tagline
                    : '${mode.tagline} · Récord ${stats.bestScore}',
                onTap: () => context.push(mode.route),
              );
            }),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final profile = ref.watch(gameProfileProvider);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Text(
                  '${profile.level}',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nivel ${profile.level}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      '${profile.xpToNextLevel} XP para el siguiente nivel',
                      style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (profile.dayStreak > 0)
                Row(
                  children: [
                    Icon(
                      Icons.local_fire_department,
                      size: 20,
                      color: Colors.orange.shade700,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${profile.dayStreak}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: profile.levelProgress,
              minHeight: 8,
              backgroundColor: colorScheme.onPrimary.withValues(alpha: 0.35),
              valueColor: AlwaysStoppedAnimation(colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}
