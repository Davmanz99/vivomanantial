import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/section_heading.dart';
import '../../../auth/presentation/widgets/account_invite.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../bible/presentation/widgets/reading_plan_card.dart';
import '../../../daily_verse/presentation/widgets/daily_verse_card.dart';
import '../../../games/presentation/widgets/daily_challenge_card.dart';
import '../../../service/presentation/pages/service_order_page.dart';
import '../../../service/presentation/providers/service_order_providers.dart';
import '../widgets/home_greeting.dart';
import '../widgets/quick_access_grid.dart';
import '../widgets/upcoming_classes.dart';

/// The home screen, organised by *when* something matters rather than by what
/// section it belongs to.
///
/// Today's material comes first (the verse, the chapter you were on, the
/// challenge that expires tonight), then what is coming up this week, and only
/// then the map of the app. The sections that browse content are a compact
/// grid at the bottom instead of a stack of full-width rows: they don't change
/// between visits, so they don't need to compete with the parts that do.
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

    return AccountInvite(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Vivo Manantial'),
          actions: [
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
            const UpcomingClasses(),
            const SizedBox(height: 26),
            const SectionHeading(title: 'Explorar'),
            const SizedBox(height: 10),
            const QuickAccessGrid(),
          ],
        ),
      ),
    );
  }
}
