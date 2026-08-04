import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/core/utils/text_normalizer.dart';
import 'package:vivo_manantial/features/bible/domain/bible_reader_route.dart';
import 'package:vivo_manantial/features/bible/domain/bible_reference_parser.dart';
import 'package:vivo_manantial/features/bible/presentation/pages/book_reader_page.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

/// A snippet of Génesis 1:25, far enough down the chapter to be off screen
/// when the reader opens at the top.
const _verse25 = 'E hizo Dios animales de la tierra según su género';

const _verse1 = 'En el principio creó Dios los cielos y la tierra.';

Future<ProviderContainer> _openReader(
  WidgetTester tester, {
  required String book,
  required int chapter,
  int? verse,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );

  // Real I/O, which the fake clock in `pump` cannot advance.
  await tester.runAsync(() => rootBundle.loadString('assets/libros/${slugify(book)}.txt'));

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: BookReaderPage(bookName: book, initialChapter: chapter, initialVerse: verse),
      ),
    ),
  );

  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }

  return container;
}

/// Verse rows are `RichText` — the verse number and the verse text are two
/// spans of one paragraph — so the plain text finders have to be told to
/// look inside them.
Finder _verse(String snippet) => find.textContaining(snippet, findRichText: true);

/// Whether [finder] resolves to something actually inside the viewport, as
/// opposed to merely existing in the tree.
bool _isOnScreen(WidgetTester tester, Finder finder) {
  final rect = tester.getRect(finder);
  final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
  return rect.top < screen.height && rect.bottom > 0;
}

void main() {
  group('findBibleReferences', () {
    test('keeps the verse a citation names', () {
      final reference = findBibleReferences('Ver Juan 3:16 hoy').single.reference;

      expect(reference.book, 'Juan');
      expect(reference.chapter, 3);
      expect(reference.verse, 16);
    });

    test('anchors a range on its first verse', () {
      expect(findBibleReferences('1 Corintios 13:4-7').single.reference.verse, 4);
    });

    test('leaves a chapter-only reference without a verse', () {
      expect(findBibleReferences('Romanos 12 enseña').single.reference.verse, isNull);
    });
  });

  group('bibleReaderRoute', () {
    test('carries the verse when there is one', () {
      expect(
        bibleReaderRoute(book: '1 Corintios', chapter: 13, verse: 4),
        '/bible/1%20Corintios?chapter=13&verse=4',
      );
    });

    test('omits the anchor for a whole chapter', () {
      expect(bibleReaderRoute(book: 'Romanos', chapter: 12), '/bible/Romanos?chapter=12');
    });
  });

  group('the reader honours the verse a link points at', () {
    // The reader stops the narrator when it disposes, and there is no TTS
    // engine behind a test binding.
    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async => 1);
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
    });

    testWidgets('opens scrolled to the verse, not to the top of the chapter', (tester) async {
      final container = await _openReader(tester, book: 'Génesis', chapter: 1, verse: 25);
      addTearDown(container.dispose);

      expect(_verse(_verse25), findsOneWidget);
      expect(_isOnScreen(tester, _verse(_verse25)), isTrue);
      expect(_verse(_verse1), findsNothing,
          reason: 'la vista debería haber pasado el principio del capítulo');
    });

    testWidgets('marks the verse so it can be picked out of the chapter', (tester) async {
      final container = await _openReader(tester, book: 'Génesis', chapter: 1, verse: 25);
      addTearDown(container.dispose);

      final row = tester.widget<Material>(
        find.ancestor(of: _verse(_verse25), matching: find.byType(Material)).first,
      );

      expect(row.shape, isA<RoundedRectangleBorder>());
      expect(row.color, isNot(Colors.transparent));
    });

    testWidgets('a chapter link still opens at the top', (tester) async {
      final container = await _openReader(tester, book: 'Génesis', chapter: 1);
      addTearDown(container.dispose);

      expect(_isOnScreen(tester, _verse(_verse1)), isTrue);
      expect(_verse(_verse25), findsNothing);
    });

    testWidgets('a verse the chapter does not have leaves the reader at the top', (tester) async {
      // Salmos 117 is two verses long; a stale link to :9 has nowhere to go,
      // and the chapter is still the right place to be.
      final container = await _openReader(tester, book: 'Salmos', chapter: 117, verse: 9);
      addTearDown(container.dispose);

      expect(find.text('Salmos 117'), findsWidgets);
    });
  });
}
