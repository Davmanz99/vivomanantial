import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vivo_manantial/core/theme/app_theme.dart';
import 'package:vivo_manantial/features/presenter/presentation/providers/presenter_controller.dart';
import 'package:vivo_manantial/features/presenter/presentation/widgets/bible_library.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

/// The Bible tab of the projection console, at the width it has there.
void main() {
  late ProviderContainer container;

  Future<void> pumpTab(WidgetTester tester) async {
    // A read cached by one test never completes in the next one's clock.
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.dark(Colors.indigo),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 300, height: 560, child: BibleLibraryTab()),
          ),
        ),
      ),
    ));
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    debugDefaultTargetPlatformOverride = null;
  }

  /// Lets a book be read from the assets, then draws the result.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  PresenterState read() => container.read(presenterProvider);

  Future<void> pick(WidgetTester tester, String label) async {
    final cell = find.text(label);
    await tester.scrollUntilVisible(cell, 120, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(cell);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    await tester.tap(cell);
    await settle(tester);
  }

  testWidgets('book, chapter, verse: Salmos 62 goes up to its last verse', (tester) async {
    await pumpTab(tester);

    await pick(tester, 'Salmos');
    expect(find.text('Cap. 62'), findsNothing);
    await pick(tester, '62');

    // The whole chapter is open in the centre: its title and 12 verses.
    expect(read().openDeck?.title, 'Salmos 62');
    expect(read().openDeck?.slides, hasLength(13));
    expect(find.text('Cap. 62'), findsOneWidget);
    expect(find.text('13'), findsNothing);

    // One click leaves the verse waiting, the second puts it on the screens.
    await tester.tap(find.text('12'));
    await tester.pump();
    expect(read().previewSlide?.label, 'Salmos 62:12');
    expect(read().liveSlide, isNull);
    await tester.tap(find.text('12'));
    await tester.pump();
    expect(read().liveSlide?.text, endsWith('conforme a su obra.'));

    await tester.tap(find.byTooltip('Capítulo siguiente'));
    await settle(tester);
    expect(read().openDeck?.title, 'Salmos 63');
    // What is on the screens is not touched by looking further.
    expect(read().liveSlide?.label, 'Salmos 62:12');

    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('a citation opens just those verses and moves the picker there', (tester) async {
    await pumpTab(tester);

    await tester.enterText(find.byType(TextField), 'jn 3:16-18');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Abrir Juan 3:16-18'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);

    expect(read().openDeck?.slides, hasLength(4));
    expect(find.text('Juan'), findsOneWidget);
    expect(find.text('Cap. 3'), findsOneWidget);

    // One that does not exist says how many there are.
    await tester.enterText(find.byType(TextField), 'Juan 40');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.text('Juan tiene 21 capítulos.'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('part of a name offers the books', (tester) async {
    await pumpTab(tester);
    await tester.enterText(find.byType(TextField), 'sam');
    await tester.pump();
    expect(find.text('1 Samuel'), findsOneWidget);
    expect(find.text('2 Samuel'), findsOneWidget);
    await tester.tap(find.text('2 Samuel'));
    await settle(tester);
    expect(find.text('24'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the words of a verse find it, and it waits inside its chapter', (tester) async {
    await pumpTab(tester);
    await tester.enterText(find.byType(TextField), 'de tal manera amó Dios');
    await tester.pump(const Duration(milliseconds: 300));
    // The index reads the 66 books.
    for (var i = 0; i < 80 && find.text('Juan 3:16').evaluate().isEmpty; i++) {
      await settle(tester);
    }
    await tester.tap(find.text('Juan 3:16'));
    await settle(tester);
    expect(read().openDeck?.title, 'Juan 3');
    expect(read().previewSlide?.label, 'Juan 3:16');
    await finish(tester);
    await tester.pump(const Duration(minutes: 11));
  });
}
