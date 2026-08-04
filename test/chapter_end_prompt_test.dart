import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/core/utils/text_normalizer.dart';
import 'package:vivo_manantial/features/bible/presentation/pages/book_reader_page.dart';
import 'package:vivo_manantial/features/bible/presentation/providers/reading_progress_providers.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

Future<ProviderContainer> _openReader(
  WidgetTester tester, {
  required String book,
  required int chapter,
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
        home: BookReaderPage(bookName: book, initialChapter: chapter),
      ),
    ),
  );

  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }

  return container;
}

/// Scrolls to the bottom, where the end-of-chapter prompt lives.
Future<void> _scrollToEnd(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump();
  }
}

void main() {
  // The reader stops the narrator when it disposes, and there is no TTS
  // engine behind a test binding — answer the channel so the teardown of
  // every one of these tests doesn't fail on a missing plugin.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async => 1);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
  });

  testWidgets('opening a chapter never marks it on its own', (tester) async {
    // Salmos 117 is two verses, so its prompt is on screen immediately —
    // even then, reading is the reader's claim to make, not the app's.
    final container = await _openReader(tester, book: 'Salmos', chapter: 117);
    addTearDown(container.dispose);

    expect(container.read(readChaptersProvider.notifier).isRead('Salmos', 117), isFalse);
  });

  testWidgets('the prompt closes the chapter and marks it when confirmed', (tester) async {
    final container = await _openReader(tester, book: 'Salmos', chapter: 117);
    addTearDown(container.dispose);

    await _scrollToEnd(tester);
    expect(find.text('¿Terminaste de leer Salmos 117?'), findsOneWidget);

    await tester.tap(find.text('Marcar como leído'));
    await tester.pump();

    expect(container.read(readChaptersProvider.notifier).isRead('Salmos', 117), isTrue);
    expect(find.text('Leíste Salmos 117'), findsOneWidget);
  });

  testWidgets('a long chapter only shows the prompt at the end', (tester) async {
    final container = await _openReader(tester, book: 'Génesis', chapter: 1);
    addTearDown(container.dispose);

    expect(find.text('Marcar como leído'), findsNothing,
        reason: 'no debería verse antes de terminar de leer');

    await _scrollToEnd(tester);

    expect(find.text('¿Terminaste de leer Génesis 1?'), findsOneWidget);
    await tester.tap(find.text('Marcar como leído'));
    await tester.pump();

    expect(container.read(readChaptersProvider.notifier).isRead('Génesis', 1), isTrue);
  });

  testWidgets('a marked chapter can be un-marked from the same prompt', (tester) async {
    final container = await _openReader(tester, book: 'Salmos', chapter: 117);
    addTearDown(container.dispose);

    await _scrollToEnd(tester);
    await tester.tap(find.text('Marcar como leído'));
    await tester.pump();
    expect(container.read(readChaptersProvider.notifier).isRead('Salmos', 117), isTrue);

    await tester.tap(find.text('Quitar marca'));
    await tester.pump();

    expect(container.read(readChaptersProvider.notifier).isRead('Salmos', 117), isFalse);
  });

  testWidgets('the prompt offers the next chapter', (tester) async {
    final container = await _openReader(tester, book: 'Salmos', chapter: 117);
    addTearDown(container.dispose);

    await _scrollToEnd(tester);

    expect(find.text('Continuar en Salmos 118'), findsOneWidget);
  });

  testWidgets('the last chapter of a book offers nowhere to continue', (tester) async {
    // Judas has a single chapter, so it is both the first and the last.
    final container = await _openReader(tester, book: 'Judas', chapter: 1);
    addTearDown(container.dispose);

    await _scrollToEnd(tester);

    expect(find.text('¿Terminaste de leer Judas 1?'), findsOneWidget);
    expect(find.textContaining('Continuar en'), findsNothing);
  });
}
