import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/pages/account_page.dart';
import '../features/bible/presentation/pages/bible_search_page.dart';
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
import '../features/notes/presentation/pages/received_notes_page.dart';
import '../features/notes/presentation/pages/verse_notes_page.dart';
import '../features/presenter/presentation/pages/presenter_page.dart';
import '../features/service/presentation/pages/pulpit_page.dart';
import '../features/service/presentation/pages/received_service_page.dart';
import '../features/service/presentation/pages/service_order_page.dart';
import '../features/service/presentation/pages/shared_service_page.dart';
import '../features/service/presentation/pages/service_point_editor_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/study/presentation/pages/study_desk_page.dart';
import '../features/strong/presentation/pages/strong_dictionary_page.dart';
import '../features/strong/presentation/pages/strong_entry_page.dart';
import '../features/quizzes/presentation/pages/host_session_page.dart';
import '../features/quizzes/presentation/pages/join_quiz_page.dart';
import '../features/quizzes/presentation/pages/play_session_page.dart';
import '../features/quizzes/presentation/pages/quiz_editor_page.dart';
import '../features/quizzes/presentation/pages/quiz_moderation_page.dart';
import '../features/quizzes/presentation/pages/quizzes_page.dart';
import '../features/strong/presentation/pages/strong_verse_page.dart';
import 'main_navigation_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    // The five places the reader moves between all day, each on its own tab
    // with its own back stack. Only the section *roots* live in the shell:
    // what opens from them (a chapter, a hymn, a class) is a top-level route
    // below, so it covers the whole screen, bar included, and comes back to
    // whichever tab it was opened from.
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainNavigationShell(navigationShell: navigationShell),
      branches: [
        for (final (path, page) in const [
          ('/', HomePage()),
          ('/bible', BibleTab(library: BookSelectorPage())),
          ('/hymnal', HymnListPage()),
          ('/lessons', LessonListPage()),
          ('/expositor', ExpositorListPage()),
        ])
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: path,
                builder: (context, state) => path == '/' ? page : BackToHomeTab(child: page),
              ),
            ],
          ),
      ],
    ),
    GoRoute(path: '/settings', builder: (context, state) => const SettingsPage()),
    // The projection console, for the computer running the screens. Left out
    // of the web version altogether: a browser cannot run its server.
    if (!kIsWeb)
      GoRoute(path: PresenterPage.route, builder: (context, state) => const PresenterPage()),
    GoRoute(path: AccountPage.route, builder: (context, state) => const AccountPage()),
    GoRoute(path: '/saved', builder: (context, state) => const SavedItemsPage()),
    GoRoute(path: VerseNotesPage.route, builder: (context, state) => const VerseNotesPage()),
    // Notes on verses someone sent: they ride in the link, like a service.
    GoRoute(
      path: '/nota/:data',
      builder: (context, state) => ReceivedNotesPage(data: state.pathParameters['data']!),
    ),
    GoRoute(path: '/games', builder: (context, state) => const GamesHubPage()),
    GoRoute(path: QuizzesPage.route, builder: (context, state) => const QuizzesPage()),
    GoRoute(
      path: QuizEditorPage.route,
      // The id rides in the URL rather than `extra`, so a browser refresh
      // while writing reopens the same quiz.
      builder: (context, state) => QuizEditorPage(quizId: state.uri.queryParameters['id']),
    ),
    GoRoute(
      path: QuizModerationPage.route,
      builder: (context, state) => const QuizModerationPage(),
    ),
    GoRoute(
      path: '/quizzes/partida/:id',
      builder: (context, state) => HostSessionPage(sessionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/quizzes/jugar/:id',
      builder: (context, state) => PlaySessionPage(sessionId: state.pathParameters['id']!),
    ),
    // What the QR codes open.
    GoRoute(
      path: JoinQuizPage.route,
      builder: (context, state) =>
          JoinQuizPage(initialCode: state.uri.queryParameters['codigo'] ?? ''),
    ),
    // A service someone shared with their team, from its link or QR.
    GoRoute(
      path: '/compartido/:code',
      builder: (context, state) => SharedServicePage(code: state.pathParameters['code']!),
    ),
    // A copy of a service someone sent: the whole order rides in the link.
    GoRoute(
      path: '/recibir/:data',
      builder: (context, state) => ReceivedServicePage(data: state.pathParameters['data']!),
    ),
    GoRoute(
      path: ServiceOrderPage.route,
      builder: (context, state) => const ServiceOrderPage(),
      routes: [
        // Nested so closing the pulpit lands back on the order it is running,
        // even when the service was started from a cold link.
        GoRoute(
          path: 'pulpito',
          builder: (context, state) => const PulpitPage(),
        ),
        // Addressed by the point's key rather than by `extra`, so preparing a
        // sermon survives the app being backgrounded and restored.
        GoRoute(
          path: ServicePointEditorPage.route,
          builder: (context, state) => ServicePointEditorPage(
            itemKey: state.uri.queryParameters['punto'] ?? '',
          ),
        ),
      ],
    ),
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
    // Addressed by the lesson's stable id, so the route survives being
    // reached without `extra` — from a saved item, a link, or a restored
    // navigation stack.
    GoRoute(
      path: '/lessons/:id',
      builder: (context, state) => LessonDetailPage(
        lessonId: state.pathParameters['id']!,
        initialLesson: state.extra as Lesson?,
      ),
    ),
    GoRoute(
      path: '/expositor/:id',
      builder: (context, state) => ExpositorDetailPage(
        classId: state.pathParameters['id']!,
        initialClass: state.extra as ExpositorClass?,
      ),
    ),
    // Declared before `:book`, which would otherwise swallow it and open
    // a reader for a book named "buscar".
    GoRoute(
      path: '/bible/buscar',
      builder: (context, state) => BibleSearchPage(
        // Carried in the URL so the book picker can hand over what was
        // already typed there instead of asking for it twice.
        initialQuery: state.uri.queryParameters['q'] ?? '',
      ),
    ),
    // The list of books with the reading plan, which on the web gives its tab
    // to the study desk.
    GoRoute(path: bibleLibraryRoute, builder: (context, state) => const BookSelectorPage()),
    GoRoute(
      path: '/bible/:book',
      builder: (context, state) => BookReaderPage(
        // A voice request for another book replaces the reader in place. With
        // nothing under it, go_router reuses the page, so without a key per
        // book the old reader's state would carry on showing the old book.
        key: ValueKey('reader-${state.pathParameters['book']}'),
        bookName: state.pathParameters['book']!,
        initialChapter: int.tryParse(state.uri.queryParameters['chapter'] ?? ''),
        // Present whenever the link came from a citation that named a
        // verse — a reference inside a lesson, a saved verse, a game's
        // verse panel.
        initialVerse: int.tryParse(state.uri.queryParameters['verse'] ?? ''),
        initialToVerse: int.tryParse(state.uri.queryParameters['to'] ?? ''),
        autoplay: state.uri.queryParameters['leer'] == '1',
      ),
      routes: [
        // Nested under the book so the word study keeps the reader
        // behind it: closing it lands back in the passage it came from,
        // even when it was opened from a cold link.
        GoRoute(
          path: 'strong',
          builder: (context, state) => StrongVersePage(
            book: state.pathParameters['book']!,
            chapter: int.tryParse(state.uri.queryParameters['chapter'] ?? '') ?? 1,
            verse: int.tryParse(state.uri.queryParameters['verse'] ?? '') ?? 1,
          ),
        ),
      ],
    ),
    GoRoute(
      path: StrongDictionaryPage.route,
      builder: (context, state) => const StrongDictionaryPage(),
      routes: [
        GoRoute(
          path: ':code',
          builder: (context, state) => StrongEntryPage(code: state.pathParameters['code']!),
        ),
      ],
    ),
    GoRoute(
      path: '/hymnal/:number',
      builder: (context, state) =>
          HymnDetailPage(number: int.parse(state.pathParameters['number']!)),
    ),
  ],
);
