import 'package:go_router/go_router.dart';

import '../features/accessible/presentation/pages/big_bible_pages.dart';
import '../features/accessible/presentation/pages/big_daily_verse_page.dart';
import '../features/accessible/presentation/pages/big_home_page.dart';
import '../features/accessible/presentation/pages/big_hymn_pages.dart';
import '../features/accessible/presentation/pages/big_settings_page.dart';
import '../features/accessible/presentation/pages/big_verse_picker_pages.dart';
import '../features/bible/domain/bible_books.dart';

/// Routes of the large-print mode. A separate router rather than extra
/// routes on [appRouter]: the mode is a different, much smaller app, and
/// nothing in it should be able to link out into a screen with small type.
final accessibleRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const BigHomePage()),
    GoRoute(path: '/versiculo', builder: (context, state) => const BigDailyVersePage()),
    GoRoute(path: '/ajustes', builder: (context, state) => const BigSettingsPage()),
    GoRoute(
      path: '/biblia',
      builder: (context, state) => const BigTestamentsPage(),
      routes: [
        GoRoute(
          path: 'antiguo',
          builder: (context, state) => const BigBooksPage(testament: Testament.old),
        ),
        GoRoute(
          path: 'nuevo',
          builder: (context, state) => const BigBooksPage(testament: Testament.brandNew),
        ),
      ],
    ),
    GoRoute(
      path: '/libro/:book',
      builder: (context, state) => BigChaptersPage(book: state.pathParameters['book']!),
      routes: [
        GoRoute(
          path: ':chapter',
          builder: (context, state) => BigReaderPage(
            book: state.pathParameters['book']!,
            chapter: int.tryParse(state.pathParameters['chapter']!) ?? 1,
            verse: int.tryParse(state.uri.queryParameters['verse'] ?? ''),
          ),
          routes: [
            GoRoute(
              path: 'desde',
              builder: (context, state) => BigFromVersePage(
                book: state.pathParameters['book']!,
                chapter: int.tryParse(state.pathParameters['chapter']!) ?? 1,
              ),
            ),
            GoRoute(
              path: 'hasta/:from',
              builder: (context, state) => BigToVersePage(
                book: state.pathParameters['book']!,
                chapter: int.tryParse(state.pathParameters['chapter']!) ?? 1,
                from: int.tryParse(state.pathParameters['from']!) ?? 1,
              ),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/himnos',
      builder: (context, state) => const BigHymnKeypadPage(),
      routes: [
        // Before `:number`, which would otherwise try to parse "lista".
        GoRoute(path: 'lista', builder: (context, state) => const BigHymnListPage()),
        GoRoute(
          path: ':number',
          builder: (context, state) =>
              BigHymnPage(number: int.tryParse(state.pathParameters['number']!) ?? 0),
        ),
      ],
    ),
  ],
);
