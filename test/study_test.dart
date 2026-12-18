import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/core/utils/bible_verse_parser.dart';
import 'package:vivo_manantial/core/utils/text_normalizer.dart';
import 'package:vivo_manantial/features/bible/domain/bible_books.dart';
import 'package:vivo_manantial/features/bible/domain/entities/bible_verse.dart';
import 'package:vivo_manantial/features/bible/presentation/pages/book_selector_page.dart';
import 'package:vivo_manantial/features/bible/presentation/providers/bible_providers.dart';
import 'package:vivo_manantial/features/notes/presentation/providers/verse_notes_providers.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/features/study/data/study_repository.dart';
import 'package:vivo_manantial/features/study/domain/study_place.dart';
import 'package:vivo_manantial/features/study/domain/study_resources.dart';
import 'package:vivo_manantial/features/study/domain/study_text.dart';
import 'package:vivo_manantial/features/study/presentation/pages/study_desk_page.dart';
import 'package:vivo_manantial/features/study/presentation/providers/study_providers.dart';

/// The assets are bundled for the web only, so the tests read them from disk.
final _repository = StudyRepository((path) async => File(path).readAsStringSync());

List<BibleVerse> _verses(String book) => [
      for (final line in parseBibleVerseLines(
        File('assets/libros/${slugify(book)}.txt').readAsStringSync(),
      ))
        BibleVerse(book: book, chapter: line.chapter, number: line.number, text: line.text),
    ];

void main() {
  group('el marcado de las notas', () {
    test('separa citas, artículos y estilos', () {
      final blocks = parseStudyText(
        '# Contexto\nVer {r43001001-43001003|Juan 1:1–3} y {d841658|Elifelet}.\n- {i|logos}',
      );

      expect(blocks.map((b) => b.kind), [
        StudyBlockKind.heading,
        StudyBlockKind.paragraph,
        StudyBlockKind.item,
      ]);
      expect(blocks[1].text, 'Ver Juan 1:1–3 y Elifelet.');
      final passage = blocks[1].spans.whereType<PassageSpan>().single;
      expect((passage.start, passage.end), (43001001, 43001003));
      expect(blocks[1].spans.whereType<ArticleSpan>().single.articleId, '841658');
      expect((blocks[2].spans.single as PlainSpan).italic, isTrue);
    });

    test('divide una introducción por sus títulos', () {
      final sections = sectionsOf(parseStudyText('Inicio\n# Autor\nUno\nDos\n# Vacío\n# Fin\nX'));
      expect(sections.map((s) => s.title), ['', 'Autor', 'Fin']);
      expect(sections[1].blocks, hasLength(2));
    });
  });

  group('las referencias escritas', () {
    final cases = {
      'Juan 3:16': const StudyPlace('Juan', 3, 16),
      'jn 3 16': const StudyPlace('Juan', 3, 16),
      '1co 13': const StudyPlace('1 Corintios', 13),
      '1 jn 4:8': const StudyPlace('1 Juan', 4, 8),
      'salmo 23': const StudyPlace('Salmos', 23),
      'GENESIS': const StudyPlace('Génesis', 1),
      'ap 22.21': const StudyPlace('Apocalipsis', 22, 21),
    };
    for (final MapEntry(key: typed, value: place) in cases.entries) {
      test('"$typed" abre $place', () => expect(parseTypedReference(typed), place));
    }

    for (final typed in ['amor', 'es', 'juan 99', 'de tal manera', 'xyz 3', '']) {
      test('"$typed" no es una cita', () => expect(parseTypedReference(typed), isNull));
    }
  });

  test('pasar de capítulo continúa en el libro siguiente', () {
    expect(const StudyPlace('Malaquías', 4).nextChapter, const StudyPlace('Mateo', 1));
    expect(const StudyPlace('Mateo', 1).previousChapter, const StudyPlace('Malaquías', 4));
    expect(const StudyPlace('Apocalipsis', 22).isLast, isTrue);
  });

  test('las citas se leen como se escriben', () {
    expect(passageLabel(43003016, 43003016), 'Juan 3:16');
    expect(passageLabel(43003016, 43003018), 'Juan 3:16–18');
    expect(passageLabel(43003036, 43004002), 'Juan 3:36–4:2');
    expect(placeOfCode(67001001), isNull);
  });

  group('los recursos publicados', () {
    test('cada capítulo de la Biblia tiene contexto', () async {
      for (final (i, book) in bibleBooks.indexed) {
        final notes = await _repository.notesOf(i + 1);
        final intro = await _repository.introOf(i + 1);
        expect(intro.tyndale, isNotEmpty, reason: book);
        expect(intro.biblica, isNotEmpty, reason: book);
        for (var chapter = 1; chapter <= chapterCountOf(book); chapter++) {
          expect(
            notes.passagesOf(chapter),
            isNotEmpty,
            reason: '$book $chapter no tiene nota de pasaje',
          );
        }
      }
    });

    test('no queda HTML ni marcado a medias en ninguna nota', () async {
      final leftover = RegExp(r'</?[a-z]+[ >]|&[a-z]+;|[{}|]');
      for (var book = 1; book <= 66; book++) {
        final notes = await _repository.notesOf(book);
        for (final note in [...notes.tyndale, ...notes.biblica]) {
          for (final block in parseStudyText(note.text)) {
            expect(block.text, isNot(matches(leftover)), reason: note.title);
          }
        }
      }
    });

    test('todos los artículos de un capítulo están en el diccionario', () async {
      final index = DictionaryIndex(await _repository.dictionaryIndex());
      expect(index.entries.length, greaterThan(5000));
      for (var book = 1; book <= 66; book++) {
        for (final ids in (await _repository.articlesOf(book)).values) {
          for (final id in ids) {
            expect(index[id], isNotNull, reason: '$id del libro $book');
          }
        }
      }
      // Every shard is where the index says it is.
      for (var i = 0; i < index.entries.length; i += dictionaryShardSize) {
        expect(await _repository.article(i, index.entries[i].id), isNotNull);
      }
    });

    test('el mapa llama a las paradas como la Reina-Valera en ese versículo', () async {
      final atlas = await _repository.atlas();
      expect(atlas.routes, hasLength(6));

      for (final route in atlas.routes) {
        final texts = {
          for (final verse in _verses(bibleBooks[route.book - 1]))
            verse.chapter * 1000 + verse.number: foldForSearch(verse.text),
        };
        for (final stop in route.stops) {
          expect(stop.place.verses, contains(stop.verse), reason: stop.place.name);
          // "Desierto de Sinaí" may read "el desierto de Sinaí"; the last word
          // is the name proper.
          final name = stop.place.name == 'Cades-barnea'
              ? 'cades'
              : foldForSearch(stop.place.name.split(' ').last);
          expect(
            texts[stop.verse % 1000000],
            contains(name),
            reason: '${stop.place.name} en ${placeOfCode(stop.verse)}',
          );
        }
      }
    });

    test('los lugares conocidos están donde deben', () async {
      final atlas = await _repository.atlas();
      BiblePlace place(String name, String verse) {
        final at = parseTypedReference(verse)!;
        return atlas
            .placesIn(at.bookNumber, at.chapter)
            .firstWhere((place) => place.name == name);
      }

      void expectNear(BiblePlace place, double latitude, double longitude) {
        expect(place.latitude, closeTo(latitude, 0.1), reason: place.name);
        expect(place.longitude, closeTo(longitude, 0.1), reason: place.name);
      }

      expectNear(place('Jerusalén', 'juan 2'), 31.78, 35.23);
      expectNear(place('Roma', 'hechos 28'), 41.89, 12.48);
      // Caesarea on the coast, not the one in Cappadocia.
      expectNear(place('Cesarea', 'hechos 10'), 32.5, 34.89);
      expectNear(place('Sicar', 'juan 4'), 32.21, 35.28);
    });

    test('las referencias cruzadas apuntan a capítulos que existen', () async {
      for (var book = 1; book <= 66; book++) {
        for (final targets in (await _repository.referencesOf(book)).values) {
          for (final target in targets) {
            expect(placeOfCode(target.start), isNotNull, reason: '${target.start}');
          }
        }
      }
    });
  });

  group('la mesa de estudio', () {
    Future<ProviderContainer> open(
      WidgetTester tester, {
      // Tall, because the lists only build what is near the screen.
      Size size = const Size(1400, 4000),
      bool available = true,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        studyAvailableProvider.overrideWithValue(available),
        studyRepositoryProvider.overrideWithValue(_repository),
        bibleBookProvider.overrideWith((ref, book) async => _verses(book)),
      ]);
      addTearDown(container.dispose);
      container.read(studyPlaceProvider.notifier).open(const StudyPlace('Juan', 4));

      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: GoRouter(routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const BibleTab(library: BookSelectorPage()),
            ),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('en el teléfono sigue la lista de libros', (tester) async {
      await open(tester, available: false);
      expect(find.byType(BookSelectorPage), findsOneWidget);
      expect(find.byType(StudyDeskPage), findsNothing);
    });

    testWidgets('en una pantalla ancha enseña libros, texto y contexto', (tester) async {
      await open(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Antiguo Testamento'), findsOneWidget);
      expect(find.text('Juan 4 · Reina-Valera 1960'), findsOneWidget);
      expect(find.text('EL PASAJE DE JUAN 4'), findsOneWidget);
      expect(find.text('Samaritanos'), findsOneWidget);
    });

    testWidgets('tocar un versículo lleva sus notas arriba', (tester) async {
      final container = await open(tester);
      await tester.tap(find.text('Comentario'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Vino, pues, a una ciudad de Samaria'));
      await tester.pumpAndSettle();

      expect(container.read(studyPlaceProvider), const StudyPlace('Juan', 4, 5));
      expect(find.text('JUAN 4:5'), findsOneWidget);
      expect(find.text('RESTO DEL CAPÍTULO'), findsOneWidget);
    });

    testWidgets('un artículo se abre en el diccionario', (tester) async {
      final container = await open(tester);
      await tester.tap(find.text('Samaritanos'));
      await tester.pumpAndSettle();
      expect(container.read(studyToolProvider), StudyTool.dictionary);
      expect(find.text('Todos los artículos'), findsOneWidget);
    });

    testWidgets('escribir una cita lleva a ella y se puede volver', (tester) async {
      final container = await open(tester);
      await tester.enterText(find.byType(TextField), 'ro 8 28');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(container.read(studyPlaceProvider), const StudyPlace('Romanos', 8, 28));

      await tester.tap(find.byTooltip('Volver al pasaje anterior'));
      await tester.pumpAndSettle();
      expect(container.read(studyPlaceProvider), const StudyPlace('Juan', 4));
    });

    testWidgets('el mapa enseña los lugares y los viajes', (tester) async {
      await open(tester);
      await tester.tap(find.text('Mapa'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Sicar'), findsWidgets);

      await tester.ensureVisible(find.text('Primer viaje de Pablo'));
      await tester.tap(find.text('Primer viaje de Pablo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1.ª parada · Hechos 13:1'), findsOneWidget);
    });

    testWidgets('una clase se estudia junto a su pasaje', (tester) async {
      final container = await open(tester);
      // Their files load for real, which the test clock would wait for in vain.
      await tester.runAsync(() => container.read(studyClassesProvider.future));
      await tester.tap(find.text('Temario y Expositor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Expositor'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'La promesa del Espíritu Santo');
      await tester.pumpAndSettle();
      await tester.tap(find.text('La promesa del Espíritu Santo').last);
      await tester.pumpAndSettle();
      expect(find.text('Todas las clases'), findsOneWidget);
      expect(find.text('MIS APUNTES'), findsOneWidget);

      await tester.tapOnText(find.textRange.ofSubstring('Hechos 1:1-5'));
      await tester.pumpAndSettle();
      expect(container.read(studyPlaceProvider), const StudyPlace('Hechos', 1, 1));
      // The class stays beside the passage it opened.
      expect(find.text('Todas las clases'), findsOneWidget);
    });

    testWidgets('una nota se escribe en su versículo y queda marcada', (tester) async {
      final container = await open(tester);
      await tester.tap(find.textContaining('Vino, pues, a una ciudad de Samaria'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Escribir una nota'));
      await tester.pumpAndSettle();
      expect(find.text('MI NOTA DE JUAN 4:5'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(1), 'Sicar, cerca de Siquem');
      await tester.pump(const Duration(seconds: 4));
      expect(container.read(verseNotesProvider).single.label, 'Juan 4:5');

      // From another verse, the note is in the list and marked in the text.
      await tester.tap(find.textContaining('Y estaba allí el pozo de Jacob'));
      await tester.pumpAndSettle();
      expect(find.text('MI NOTA DE JUAN 4:6'), findsOneWidget);
      expect(find.text('Sicar, cerca de Siquem'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Tiene una nota tuya')), findsWidgets);
    });

    for (final width in [360.0, 900.0]) {
      testWidgets('todo cabe a $width de ancho', (tester) async {
        final container = await open(tester, size: Size(width, 720));
        expect(tester.takeException(), isNull);
        container.read(studyPlaceProvider.notifier).open(const StudyPlace('2 Tesalonicenses', 3, 5));
        for (final tool in StudyTool.values) {
          container.read(studyToolProvider.notifier).state = tool;
          container.read(studyTextVisibleProvider.notifier).state = false;
          // Not settle: the Strong's text has no bundle to load from here.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull, reason: tool.label);
        }
      });
    }
  });
}
