import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/bible/presentation/providers/bible_providers.dart';
import 'package:vivo_manantial/features/hymnal/presentation/pages/hymn_detail_page.dart';
import 'package:vivo_manantial/features/hymnal/presentation/widgets/hymn_actions_sheet.dart';
import 'package:vivo_manantial/features/hymnal/presentation/widgets/hymn_picker_sheet.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/shared/widgets/reader_chrome.dart';

/// A line from hymn 1's first stanza. Deliberately not its opening line,
/// which repeats the hymn's title and would also match the heading.
const _stanza1 = 'Adorable Creador';

Future<ProviderContainer> _openHymn(WidgetTester tester, int number) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );

  // Real I/O, which the fake clock in `pump` cannot advance.
  await tester.runAsync(() => rootBundle.loadString('assets/data/hymns.json'));

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: HymnDetailPage(number: number)),
    ),
  );

  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }

  return container;
}

/// The size the lyrics are actually rendered at.
double _lyricsFontSize(WidgetTester tester) {
  return tester.widget<Text>(find.textContaining(_stanza1).first).style!.fontSize!;
}

void main() {
  group('the hymn reader carries the Bible reader chrome', () {
    testWidgets('navigator, toolbar, save and share all live in the page', (tester) async {
      final container = await _openHymn(tester, 1);
      addTearDown(container.dispose);

      // The same two pieces the Bible reader puts above the text.
      expect(find.byType(ReaderNavigator), findsOneWidget);
      expect(find.byType(ReaderToolbar), findsOneWidget);

      // Saving and sharing sit in that toolbar, not in the app bar.
      final toolbar = find.byType(ReaderToolbar);
      expect(
        find.descendant(of: toolbar, matching: find.byIcon(Icons.bookmark_border)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: toolbar, matching: find.byIcon(Icons.share_outlined)),
        findsOneWidget,
      );
      expect(tester.widget<AppBar>(find.byType(AppBar)).actions, isNull,
          reason: 'el app bar solo lleva el botón de volver');
    });

    testWidgets('the lyrics grow and shrink like scripture', (tester) async {
      final container = await _openHymn(tester, 1);
      addTearDown(container.dispose);

      final initial = _lyricsFontSize(tester);
      expect(initial, container.read(readerFontSizeProvider));

      await tester.tap(find.byIcon(Icons.text_increase));
      await tester.pump();

      expect(_lyricsFontSize(tester), greaterThan(initial));
      // The size is the one the Bible reader uses, so it holds across both.
      expect(_lyricsFontSize(tester), container.read(readerFontSizeProvider));

      await tester.tap(find.byIcon(Icons.text_decrease));
      await tester.pump();

      expect(_lyricsFontSize(tester), initial);
    });

    testWidgets('tapping a stanza opens the actions sheet', (tester) async {
      final container = await _openHymn(tester, 1);
      addTearDown(container.dispose);

      await tester.tap(find.textContaining(_stanza1).first);
      await tester.pumpAndSettle();

      expect(find.byType(HymnActionsSheet), findsOneWidget);
      expect(find.text('Guardar himno'), findsOneWidget);
      expect(find.text('Compartir estrofa'), findsOneWidget);
      expect(find.text('Compartir himno completo'), findsOneWidget);
    });

    testWidgets('the pill opens the hymn picker and the arrows step through', (tester) async {
      final container = await _openHymn(tester, 1);
      addTearDown(container.dispose);

      await tester.tap(find.text('Himno 1'));
      await tester.pumpAndSettle();
      expect(find.byType(HymnPickerSheet), findsOneWidget);

      await tester.tapAt(const Offset(400, 20)); // dismiss the sheet
      await tester.pumpAndSettle();

      // Hymn numbers have gaps, so "next" is the next hymn in the hymnal
      // rather than the next number.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      expect(find.text('Himno 1'), findsNothing);
      expect(find.byType(ReaderNavigator), findsOneWidget);
    });

    testWidgets('a hymn number the hymnal does not have shows the missing screen',
        (tester) async {
      final container = await _openHymn(tester, 9999);
      addTearDown(container.dispose);

      expect(find.text('Himno no disponible'), findsOneWidget);
    });
  });
}
