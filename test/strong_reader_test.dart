import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/bible/domain/entities/bible_verse.dart';
import 'package:vivo_manantial/features/bible/presentation/widgets/verse_actions_sheet.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/features/strong/presentation/pages/strong_dictionary_page.dart';
import 'package:vivo_manantial/features/strong/presentation/pages/strong_entry_page.dart';
import 'package:vivo_manantial/features/strong/presentation/pages/strong_verse_page.dart';
import 'package:vivo_manantial/routes/app_router.dart';
import 'package:vivo_manantial/shared/widgets/search_field.dart';

/// The Strong's screens read their assets straight off disk, which `pump`'s
/// fake clock cannot advance — so the reads get real time, and then the pump
/// loop runs until the spinner clears.
Future<void> _pumpPage(WidgetTester tester, Widget page) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      // A real router, because every word on these screens is a link into
      // another one of them.
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(path: '/', builder: (context, state) => page),
            ...appRouter.configuration.routes.whereType<GoRoute>()
          ],
        ),
      ),
    ),
  );

  await _settle(tester);
}

/// Pumps with real time until the spinner clears, and then a few frames more.
///
/// The extra frames matter: these screens load a second asset behind the one
/// they show a spinner for — the verse as the reader has it — and stopping at
/// the spinner would catch the page half dressed. A spinner also animates
/// forever, which is why none of this can be `pumpAndSettle`.
Future<void> _settle(WidgetTester tester) async {
  var settled = 0;
  for (var attempt = 0; attempt < 40; attempt++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();

    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      if (++settled == 5) return;
    }
  }
}

/// The word rows sit below the fold on a test-sized screen, and a lazy list
/// hasn't built what it hasn't shown.
Future<void> _scrollTo(WidgetTester tester, Finder finder) {
  return tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
}

void main() {
  setUpAll(() async {
    // Warms the bundle cache so the screens resolve within a microtask that
    // `pump` can drain, instead of sitting on their spinners.
    await rootBundle.loadString('assets/strong/dict/H0.json');
    await rootBundle.loadString('assets/libros/genesis.txt');
  });

  testWidgets('a verse shows its original words and their numbers', (tester) async {
    await _pumpPage(
      tester,
      const StrongVersePage(book: 'Génesis', chapter: 1, verse: 1),
    );

    expect(find.text('Génesis 1:1'), findsOneWidget);
    expect(find.textContaining('5 palabras con número de Strong'), findsOneWidget);

    // The tagged text is the reader's own 1960, not a second revision of it.
    expect(find.text('Reina-Valera 1960'.toUpperCase()), findsOneWidget);

    // One row per tagged phrase, carrying its number and what it means.
    await _scrollTo(tester, find.text('H430'));
    expect(find.text('Dios'), findsOneWidget);
    expect(find.textContaining('elojím'), findsOneWidget);
  });

  testWidgets('tapping a word opens its definition', (tester) async {
    await _pumpPage(
      tester,
      const StrongVersePage(book: 'Génesis', chapter: 1, verse: 1),
    );

    await _scrollTo(tester, find.text('Dios'));
    await tester.tap(find.text('Dios'));
    await _settle(tester);

    expect(find.byType(StrongEntryPage), findsOneWidget);
    expect(find.text('elojím'), findsOneWidget);
    expect(find.text('Dios (dioses)'), findsOneWidget);
    expect(find.textContaining('plural de'), findsOneWidget);
  });

  testWidgets('a definition links on to the words it cites', (tester) async {
    await _pumpPage(tester, const StrongEntryPage(code: 'G26'));

    expect(find.text('agápe'), findsOneWidget);
    expect(find.text('ágape'), findsOneWidget);

    // "de G25" — the cross-reference is a link, not decoration.
    expect(find.textContaining('G25'), findsWidgets);
  });

  testWidgets('the dictionary finds a word by its Spanish meaning', (tester) async {
    await _pumpPage(tester, const StrongDictionaryPage());

    // Before anything is typed it explains itself rather than showing 14,197
    // rows nobody asked for.
    expect(find.textContaining('Qué son los números de Strong'), findsOneWidget);

    await tester.enterText(find.byType(SearchField), 'H430');
    await _settle(tester);

    expect(find.text('elojím'), findsOneWidget);
  });

  testWidgets('the verse sheet offers the word study', (tester) async {
    await _pumpPage(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => VerseActionsSheet.show(
                context,
                verse: const BibleVerse(
                  book: 'Génesis',
                  chapter: 1,
                  number: 1,
                  text: 'En el principio creó Dios los cielos y la tierra.',
                ),
                onListen: () {},
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    // The sheet is scrollable on purpose — five actions plus the verse
    // preview do not fit a short screen.
    await tester.dragUntilVisible(
      find.text('Números de Strong'),
      find.byType(SingleChildScrollView),
      const Offset(0, -60),
    );
    expect(find.text('Números de Strong'), findsOneWidget);

    await tester.tap(find.text('Números de Strong'));
    await _settle(tester);

    expect(find.byType(StrongVersePage), findsOneWidget);
  });
}
