import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/bible/domain/bible_books.dart';
import 'package:vivo_manantial/features/bible/presentation/pages/book_selector_page.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

void main() {
  group('bibleBooks split', () {
    test('the Old Testament holds 39 books ending at Malaquías', () {
      expect(oldTestamentBooks.length, 39);
      expect(oldTestamentBooks.first, 'Génesis');
      expect(oldTestamentBooks.last, 'Malaquías');
    });

    test('the New Testament holds 27 books starting at Mateo', () {
      expect(newTestamentBooks.length, 27);
      expect(newTestamentBooks.first, 'Mateo');
      expect(newTestamentBooks.last, 'Apocalipsis');
    });

    test('together they reproduce the canonical list exactly', () {
      expect([...oldTestamentBooks, ...newTestamentBooks], bibleBooks);
    });

    test('classifies a book into its testament', () {
      expect(testamentOf('Salmos'), Testament.old);
      expect(testamentOf('Apocalipsis'), Testament.brandNew);
    });
  });

  group('BookSelectorPage', () {
    Future<void> pumpSelector(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: BookSelectorPage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('opens on the Old Testament and says only "Biblia"', (tester) async {
      await pumpSelector(tester);

      expect(find.text('Biblia'), findsOneWidget);
      expect(find.text('Biblia Sagrada'), findsNothing);
      expect(find.text('Antiguo'), findsOneWidget);
      expect(find.text('Nuevo'), findsOneWidget);
      expect(find.text('Génesis'), findsOneWidget);
    });

    testWidgets('the Nuevo tab shows the New Testament', (tester) async {
      await pumpSelector(tester);

      await tester.tap(find.text('Nuevo'));
      await tester.pumpAndSettle();

      expect(find.text('Mateo'), findsOneWidget);
    });

    testWidgets('numbering restarts within each testament', (tester) async {
      await pumpSelector(tester);

      // Génesis is 01 of the Old Testament...
      expect(find.text('01'), findsOneWidget);

      await tester.tap(find.text('Nuevo'));
      await tester.pumpAndSettle();

      // ...and Mateo is 01 of the New, not its canonical 40.
      expect(find.text('01'), findsOneWidget);
      expect(find.text('40'), findsNothing);
    });

    testWidgets('searching spans both testaments and hides the tabs', (tester) async {
      await pumpSelector(tester);

      await tester.enterText(find.byType(TextField), 'ju');
      await tester.pumpAndSettle();

      // "Jueces" is in the Old Testament and "Juan" in the New, so a single
      // query reaching both proves the reader never has to know which half
      // to look in first. Asserting on the two topmost matches keeps this
      // independent of how many rows fit on screen.
      expect(find.text('Jueces'), findsOneWidget);
      expect(find.text('Juan'), findsOneWidget);
      expect(find.byType(TabBar), findsNothing);
    });

    testWidgets('search ignores accents', (tester) async {
      await pumpSelector(tester);

      await tester.enterText(find.byType(TextField), 'genesis');
      await tester.pumpAndSettle();

      expect(find.text('Génesis'), findsOneWidget);
    });
  });
}
