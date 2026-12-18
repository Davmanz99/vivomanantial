import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/icon_tile.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../auth/presentation/widgets/account_invite.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../bible/presentation/widgets/reading_plan_card.dart';
import '../../../daily_verse/presentation/widgets/daily_verse_card.dart';
import '../../../favorites/presentation/providers/saved_items_providers.dart';
import '../../../games/presentation/widgets/daily_challenge_card.dart';
import '../../../presenter/presentation/pages/presenter_page.dart';
import '../../../service/presentation/pages/service_order_page.dart';
import '../../../service/presentation/providers/service_order_providers.dart';
import '../../../quizzes/presentation/widgets/pending_quiz_join.dart';
import '../widgets/home_greeting.dart';
import '../widgets/upcoming_classes.dart';

/// The home screen, organised by *when* something matters rather than by what
/// section it belongs to.
///
/// Today's material comes first (the verse, the chapter you were on, the
/// challenge that expires tonight), then what is coming up this week. Moving
/// between sections is the bottom bar's job (see `MainNavigationShell`), so
/// the home no longer ends in a map of the app that the reader had to scroll
/// past everything to reach. Games stay here, next to the daily challenge they
/// grow out of, and what the reader saved sits in the top bar.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mirrors the card's own visibility rule, so the spacing below it
    // disappears with it instead of leaving a gap.
    final showsPlan = ref.watch(readingPositionProvider) != null;

    // Badged rather than hidden when empty: the order is built *before* the
    // service, so the entry point has to be visible on the trip where there
    // is nothing in it yet.
    final serviceCount = ref.watch(serviceItemsProvider).length;
    final savedCount = ref.watch(savedItemsProvider).length;

    return AccountInvite(
      child: PendingQuizJoin(
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Vivo Manantial'),
            actions: [
              // Only where a projector can be driven from: the computer at
              // the back of the church, not a phone.
              if (presenterSupported)
                IconButton(
                  icon: const Icon(Icons.cast_rounded),
                  tooltip: 'Proyección',
                  onPressed: () => context.push(PresenterPage.route),
                ),
              IconButton(
                icon: Badge(
                  isLabelVisible: serviceCount > 0,
                  label: Text('$serviceCount'),
                  child: const Icon(Icons.list_alt_rounded),
                ),
                tooltip: 'Orden del culto',
                onPressed: () => context.push(ServiceOrderPage.route),
              ),
              IconButton(
                icon: Badge(
                  isLabelVisible: savedCount > 0,
                  label: Text('$savedCount'),
                  child: const Icon(Icons.bookmark_border_rounded),
                ),
                tooltip: 'Guardados',
                onPressed: () => context.push('/saved'),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Ajustes',
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const HomeGreeting(),
              const SizedBox(height: 22),
              const DailyVerseCard(),
              const SizedBox(height: 26),
              const SectionHeading(title: 'Para hoy'),
              const SizedBox(height: 10),
              // Progress and "continue reading" in one card — they answer the
              // same question ("where am I?"), and it hides itself until there is
              // something to report.
              const ReadingPlanCard(),
              if (showsPlan) const SizedBox(height: 10),
              // Lifted out of the games hub: it is the only thing in the app that
              // expires at midnight, and it was two taps away from the screen the
              // reader actually opens.
              const DailyChallengeCard(),
              const SizedBox(height: 10),
              const _MoreGamesRow(),
              const UpcomingClasses(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The way into the rest of the games, right under the daily challenge.
class _MoreGamesRow extends StatelessWidget {
  const _MoreGamesRow();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ContentRow(
      leading: IconTile(icon: Icons.videogame_asset, color: colorScheme.secondary, size: 40),
      title: 'Más juegos',
      subtitle: 'Duelo, rosco, versículo perdido y más.',
      onTap: () => context.push('/games'),
    );
  }
}
