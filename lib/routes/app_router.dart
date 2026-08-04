import 'package:go_router/go_router.dart';

import '../features/bible/presentation/pages/book_reader_page.dart';
import '../features/bible/presentation/pages/book_selector_page.dart';
import '../features/expositor/domain/entities/expositor_class.dart';
import '../features/expositor/presentation/pages/expositor_detail_page.dart';
import '../features/expositor/presentation/pages/expositor_list_page.dart';
import '../features/favorites/presentation/pages/saved_items_page.dart';
import '../features/games/domain/entities/game_mode.dart';
import '../features/games/presentation/pages/book_order_game_page.dart';
import '../features/games/presentation/pages/games_hub_page.dart';
import '../features/games/presentation/pages/rosco_game_page.dart';
import '../features/games/presentation/pages/trivia_game_page.dart';
import '../features/games/presentation/pages/true_false_game_page.dart';
import '../features/games/presentation/pages/verse_gap_game_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/hymnal/presentation/pages/hymn_detail_page.dart';
import '../features/hymnal/presentation/pages/hymn_list_page.dart';
import '../features/lessons/domain/entities/lesson.dart';
import '../features/lessons/presentation/pages/lesson_detail_page.dart';
import '../features/lessons/presentation/pages/lesson_list_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomePage()),
    GoRoute(path: '/settings', builder: (context, state) => const SettingsPage()),
    GoRoute(path: '/saved', builder: (context, state) => const SavedItemsPage()),
    GoRoute(path: '/games', builder: (context, state) => const GamesHubPage()),
    // Each game is registered under the path its own [GameMode] declares, so
    // the hub's links and the router can't drift apart.
    GoRoute(
      path: GameMode.trivia.route,
      builder: (context, state) => TriviaGamePage(
        // The hub opens the daily challenge with `?diario=1`; without it the
        // same screen offers the theme and difficulty pickers.
        daily: state.uri.queryParameters['diario'] == '1',
      ),
    ),
    GoRoute(
      path: GameMode.rosco.route,
      builder: (context, state) => const RoscoGamePage(),
    ),
    GoRoute(
      path: GameMode.verseGap.route,
      builder: (context, state) => const VerseGapGamePage(),
    ),
    GoRoute(
      path: GameMode.trueFalse.route,
      builder: (context, state) => const TrueFalseGamePage(),
    ),
    GoRoute(
      path: GameMode.bookOrder.route,
      builder: (context, state) => const BookOrderGamePage(),
    ),
    GoRoute(
      path: '/lessons',
      builder: (context, state) => const LessonListPage(),
      routes: [
        // Addressed by the lesson's stable id, so the route survives being
        // reached without `extra` — from a saved item, a link, or a restored
        // navigation stack.
        GoRoute(
          path: ':id',
          builder: (context, state) => LessonDetailPage(
            lessonId: state.pathParameters['id']!,
            initialLesson: state.extra as Lesson?,
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/expositor',
      builder: (context, state) => const ExpositorListPage(),
      routes: [
        GoRoute(
          path: ':id',
          builder: (context, state) => ExpositorDetailPage(
            classId: state.pathParameters['id']!,
            initialClass: state.extra as ExpositorClass?,
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/bible',
      builder: (context, state) => const BookSelectorPage(),
      routes: [
        GoRoute(
          path: ':book',
          builder: (context, state) => BookReaderPage(
            bookName: state.pathParameters['book']!,
            initialChapter: int.tryParse(state.uri.queryParameters['chapter'] ?? ''),
            // Present whenever the link came from a citation that named a
            // verse — a reference inside a lesson, a saved verse, a game's
            // verse panel.
            initialVerse: int.tryParse(state.uri.queryParameters['verse'] ?? ''),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/hymnal',
      builder: (context, state) => const HymnListPage(),
      routes: [
        GoRoute(
          path: ':number',
          builder: (context, state) =>
              HymnDetailPage(number: int.parse(state.pathParameters['number']!)),
        ),
      ],
    ),
  ],
);
