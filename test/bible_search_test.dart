import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/core/utils/text_normalizer.dart';
import 'package:vivo_manantial/features/bible/data/datasources/bible_local_data_source.dart';
import 'package:vivo_manantial/features/bible/data/repositories/bible_repository_impl.dart';
import 'package:vivo_manantial/features/bible/domain/bible_books.dart';
import 'package:vivo_manantial/features/bible/domain/entities/bible_verse.dart';
import 'package:vivo_manantial/features/bible/domain/verse_search.dart';
import 'package:vivo_manantial/features/bible/presentation/pages/bible_search_page.dart';
import 'package:vivo_manantial/features/bible/presentation/providers/bible_search_providers.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/routes/app_router.dart';

/// A handful of verses standing in for the Bible, enough to tell the search
/// rules apart from one another.
final _sample = VerseSearchIndex([
  ...indexBookVerses(const [
    BibleVerse(
      book: 'Génesis',
      chapter: 1,
      number: 1,
      text: 'En el principio creó Dios los cielos y la tierra.',
    ),
  ], firstPosition: 0),
  ...indexBookVerses(const [
    BibleVerse(
      book: 'Salmos',
      chapter: 23,
      number: 1,
      text: 'Jehová es mi pastor; nada me faltará.',
    ),
    BibleVerse(
      book: 'Salmos',
      chapter: 119,
      number: 105,
      text: 'Lámpara es a mis pies tu palabra, y lumbrera a mi camino.',
    ),
  ], firstPosition: 1),
  ...indexBookVerses(const [
    BibleVerse(
      book: 'Juan',
      chapter: 1,
      number: 1,
      text: 'En el principio era el Verbo, y el Verbo era con Dios, y el Verbo era Dios.',
    ),
    BibleVerse(
      book: 'Juan',
      chapter: 3,
      number: 16,
      text: 'Porque de tal manera amó Dios al mundo, que ha dado a su Hijo unigénito, '
          'para que todo aquel que en él cree, no se pierda, mas tenga vida eterna.',
    ),
  ], firstPosition: 3),
]);

List<String> _references(VerseSearchResults results) {
  return [for (final match in results.matches) match.verse.reference];
}

/// The pieces of the verse a result would draw in bold.
List<String> _marked(VerseMatch match) {
  return [for (final (start, end) in match.highlights) match.verse.text.substring(start, end)];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('foldForSearch', () {
    test('drops accents, case and the tilde on the ñ', () {
      expect(foldForSearch('Señor'), 'senor');
      expect(foldForSearch('CORAZÓN'), 'corazon');
      expect(foldForSearch('Jehová'), 'jehova');
    });

    test('keeps the length, so a hit lands on the same character', () {
      const text = 'Lámpara es a mis pies tu palabra';
      final folded = foldForSearch(text);

      expect(folded.length, text.length);
      // The highlight ranges are computed on the folded copy and drawn on the
      // original; if the two ever drifted, the wrong words would be marked.
      final start = folded.indexOf('lampara');
      expect(text.substring(start, start + 'lampara'.length), 'Lámpara');
    });
  });

  group('VerseQuery', () {
    test('splits into words and folds them', () {
      final query = VerseQuery.parse('Amó DIOS');
      expect(query.terms, ['amo', 'dios']);
    });

    test('strips the punctuation people type around words', () {
      expect(VerseQuery.parse('¿dónde? mundo,').terms, ['donde', 'mundo']);
    });

    test('keeps a quoted phrase whole', () {
      final query = VerseQuery.parse('"lampara es a mis pies" tu');
      expect(query.terms, ['lampara es a mis pies', 'tu']);
    });

    test('a query of nothing but punctuation asks for nothing', () {
      expect(VerseQuery.parse('  ...  ').isEmpty, isTrue);
    });
  });

  group('search', () {
    test('finds a verse by words remembered out of order', () {
      final results = _sample.search(VerseQuery.parse('mundo amo Dios'));

      expect(_references(results), ['Juan 3:16']);
    });

    test('needs every word, not just one of them', () {
      expect(_sample.search(VerseQuery.parse('pastor lámpara')).isEmpty, isTrue);
    });

    test('ignores accents and case in both directions', () {
      expect(_references(_sample.search(VerseQuery.parse('JEHOVA'))), ['Salmos 23:1']);
      expect(_references(_sample.search(VerseQuery.parse('lampara'))), ['Salmos 119:105']);
    });

    test('a quoted phrase only matches it whole', () {
      expect(
        _references(_sample.search(VerseQuery.parse('"en el principio creó"'))),
        ['Génesis 1:1'],
      );
      expect(
        _sample.search(VerseQuery.parse('"creó en el principio"')).isEmpty,
        isTrue,
      );
    });

    test('puts the verse that has the words together first', () {
      // Both verses hold "principio" and "Dios"; only one holds the phrase as
      // it is remembered.
      final results = _sample.search(VerseQuery.parse('en el principio Dios'));

      expect(results.total, 2);
      expect(results.matches.first.verse.reference, 'Génesis 1:1');
    });

    test('canonical order ignores the score', () {
      final results = _sample.search(
        VerseQuery.parse('en el principio Dios'),
        sort: SearchSort.canonical,
      );

      expect(_references(results), ['Génesis 1:1', 'Juan 1:1']);
    });

    test('a testament is a way of narrowing, not of missing', () {
      expect(
        _references(_sample.search(VerseQuery.parse('Dios'), scope: SearchScope.newTestament)),
        ['Juan 1:1', 'Juan 3:16'],
      );
      expect(
        _references(_sample.search(VerseQuery.parse('Dios'), scope: SearchScope.oldTestament)),
        ['Génesis 1:1'],
      );
    });

    test('reports how many there were even when it hands back fewer', () {
      final results = _sample.search(VerseQuery.parse('Dios'), limit: 1);

      expect(results.matches.length, 1);
      expect(results.total, 3);
      expect(results.isCapped, isTrue);
    });

    test('marks each word where it falls', () {
      final match = _sample.search(VerseQuery.parse('mi pastor')).matches.single;

      expect(_marked(match), ['mi', 'pastor']);
    });

    test('marks overlapping hits once', () {
      // The quoted phrase and the loose word cover the same "pastor"; marking
      // it twice would nest one span inside another.
      final match = _sample.search(VerseQuery.parse('"es mi pastor" pastor')).matches.single;

      expect(_marked(match), ['es mi pastor']);
    });

    test('an empty query is not an invitation to return the whole Bible', () {
      expect(_sample.search(VerseQuery.parse('   ')).isEmpty, isTrue);
    });
  });

  test('the real bundled text answers a half-remembered verse', () async {
    final repository = BibleRepositoryImpl(BibleLocalDataSource());
    final verses = await repository.getVerses('Juan');
    final index = VerseSearchIndex(indexBookVerses(verses, firstPosition: 0));

    final results = index.search(VerseQuery.parse('de tal manera amo Dios al mundo'));

    expect(results.matches.first.verse.reference, 'Juan 3:16');
  });

  test('the index covers all 66 books, in order, with every verse folded', () async {
    final index = await BibleRepositoryImpl(BibleLocalDataSource()).buildSearchIndex();

    expect(index.entries.first.verse.book, bibleBooks.first);
    expect(index.entries.last.verse.book, bibleBooks.last);
    // Positions are what the canonical ordering leans on, so they have to run
    // unbroken across the seam between one book and the next.
    for (var i = 0; i < index.entries.length; i++) {
      expect(index.entries[i].position, i);
    }
    expect(index.verseCount, greaterThan(30000));
  }, timeout: const Timeout(Duration(minutes: 2)));

  group('la ruta', () {
    test('/bible/buscar es la búsqueda, no un libro llamado "buscar"', () {
      final match = appRouter.configuration.findMatch(Uri.parse(BibleSearchPage.route));

      // `:book` sits next to it under `/bible` and would happily match the
      // word; the only thing keeping it out is being declared second.
      expect((match.routes.last as GoRoute).path, '/bible/buscar');
    });

    test('lleva la consulta escrita, sin romperse con espacios ni acentos', () {
      final route = BibleSearchPage.routeFor('  amó Dios  ');

      expect(Uri.parse(route).path, BibleSearchPage.route);
      expect(Uri.parse(route).queryParameters['q'], 'amó Dios');
      expect(BibleSearchPage.routeFor('   '), BibleSearchPage.route);
    });
  });

  group('BibleSearchPage', () {
    Future<void> pumpSearch(WidgetTester tester, {String initialQuery = ''}) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            // The real index reads 4,5 MB from the bundle, which the fake
            // clock in `testWidgets` never lets finish.
            verseSearchIndexProvider.overrideWith((ref) async => _sample),
          ],
          child: MaterialApp(home: BibleSearchPage(initialQuery: initialQuery)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('explains itself before anything is typed', (tester) async {
      await pumpSearch(tester);

      expect(find.text('PRUEBA CON'), findsOneWidget);
      expect(find.textContaining('Jehová'), findsNothing);
    });

    testWidgets('an example chip runs the search it names', (tester) async {
      await pumpSearch(tester);

      await tester.tap(find.text('de tal manera amó Dios'));
      await tester.pumpAndSettle();

      expect(find.text('Juan 3:16'), findsOneWidget);
    });

    testWidgets('shows matches as they are typed, newest query winning', (tester) async {
      await pumpSearch(tester);

      await tester.enterText(find.byType(TextField), 'pastor');
      await tester.pumpAndSettle();
      expect(find.text('Salmos 23:1'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'lampara');
      await tester.pumpAndSettle();
      expect(find.text('Salmos 23:1'), findsNothing);
      expect(find.text('Salmos 119:105'), findsOneWidget);
    });

    testWidgets('opens carrying the query the book picker handed over', (tester) async {
      await pumpSearch(tester, initialQuery: 'pastor');

      expect(find.text('Salmos 23:1'), findsOneWidget);
    });

    testWidgets('a citation typed in lower case offers the way straight there', (tester) async {
      await pumpSearch(tester, initialQuery: 'juan 3:16');

      expect(find.text('Ir a Juan 3:16'), findsOneWidget);
    });

    testWidgets('says so when nothing matches, instead of showing nothing', (tester) async {
      await pumpSearch(tester, initialQuery: 'automóvil');

      expect(find.textContaining('Sin resultados'), findsOneWidget);
    });

    testWidgets('a testament chip narrows what is already on screen', (tester) async {
      await pumpSearch(tester, initialQuery: 'Dios');
      expect(find.text('Génesis 1:1'), findsOneWidget);

      await tester.tap(find.text('Nuevo'));
      await tester.pumpAndSettle();

      expect(find.text('Génesis 1:1'), findsNothing);
      expect(find.text('Juan 1:1'), findsOneWidget);
    });
  });
}
