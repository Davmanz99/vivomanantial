import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/expositor/domain/entities/expositor_class.dart';
import 'package:vivo_manantial/features/home/presentation/providers/home_providers.dart';
import 'package:vivo_manantial/features/home/presentation/widgets/home_greeting.dart';
import 'package:vivo_manantial/features/lessons/domain/entities/lesson.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';

Lesson _lesson(String date) =>
    Lesson(id: date, title: 'Lección $date', reference: 'Juan 3:16', date: date, points: const []);

ExpositorClass _class(String date) => ExpositorClass(
      id: date,
      title: 'Clase $date',
      date: date,
      classReading: 'Mateo 5',
      goldenText: '',
      centralTruth: '',
      points: const [],
    );

/// Pumps the app on a phone-width but very tall viewport.
///
/// The height is what makes the test meaningful: the home is a lazy
/// `ListView`, so on the default 800×600 surface everything below the fold is
/// never built and an assertion about it would pass or fail for the wrong
/// reason. The width stays at a real phone's, which is where the three-across
/// grid is actually under pressure.
Future<void> pumpHome(
  WidgetTester tester, {
  double textScale = 1.0,
  double width = 375,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: const VivoManantialApp(),
      ),
    ),
  );
  // Not `pumpAndSettle`: the verse card shows a progress indicator while its
  // asset loads, and an indicator never settles.
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('the five sections are a tap away in the bottom bar', (tester) async {
    await pumpHome(tester);

    // The home is about today now; the map of the app moved to the bar.
    expect(find.text('PARA HOY'), findsOneWidget);
    expect(find.text('EXPLORAR'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['Inicio', 'Biblia', 'Himnos', 'Temario', 'Expositor']) {
      expect(
        find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
        findsOneWidget,
        reason: '$label debe estar en la barra',
      );
    }

    // Games stay on the home, next to the challenge they grow out of, and
    // what the reader saved sits in the top bar.
    expect(find.text('Reto del día'), findsOneWidget);
    expect(find.text('Más juegos'), findsOneWidget);
    expect(find.byTooltip('Guardados'), findsOneWidget);
  });

  testWidgets('a tab opens its section and the home stays where it was', (tester) async {
    await pumpHome(tester);
    // Past the splash, which covers the home for its first seconds.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Reto del día').hitTestable(), findsOneWidget);

    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Himnos'),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Reto del día').hitTestable(), findsNothing);

    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Inicio'),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Reto del día').hitTestable(), findsOneWidget);
  });

  testWidgets("Android's back on another tab goes home instead of closing", (tester) async {
    await pumpHome(tester);
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Himnos'),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Reto del día').hitTestable(), findsNothing);

    // What the system back gesture does: true means the app handled it,
    // false would let Android close the app.
    final handled = await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(handled, isTrue);
    expect(find.text('Reto del día').hitTestable(), findsOneWidget);
  });

  testWidgets('the bar survives the largest text size on a narrow phone', (tester) async {
    // 320 is the narrowest screen the app still has to work on, and 1.5 is
    // the top of the font-size setting.
    await pumpHome(tester, textScale: 1.5, width: 320);

    expect(tester.takeException(), isNull);
    expect(find.text('Expositor'), findsWidgets);
  });

  testWidgets('a wide screen gets a side rail instead of the bottom bar', (tester) async {
    await pumpHome(tester, width: 1280);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  group('the greeting follows the clock', () {
    test('morning, afternoon and evening each get their own wording', () {
      expect(homeGreeting(DateTime(2026, 8, 4, 7)), 'Buenos días');
      expect(homeGreeting(DateTime(2026, 8, 4, 15)), 'Buenas tardes');
      expect(homeGreeting(DateTime(2026, 8, 4, 21)), 'Buenas noches');
      // Boundaries, where an off-by-one greets the reader wrongly for an hour.
      expect(homeGreeting(DateTime(2026, 8, 4, 11, 59)), 'Buenos días');
      expect(homeGreeting(DateTime(2026, 8, 4, 12)), 'Buenas tardes');
      expect(homeGreeting(DateTime(2026, 8, 4, 20)), 'Buenas noches');
    });

    test('the date is written out in Spanish without locale data', () {
      // 4 August 2026 is a Tuesday.
      expect(homeDateLabel(DateTime(2026, 8, 4)), 'martes, 4 de agosto');
      // A Sunday, the far end of the weekday list.
      expect(homeDateLabel(DateTime(2026, 8, 2)), 'domingo, 2 de agosto');
    });
  });

  group('the class the home points at', () {
    test('is the next one still to come, not the first in the file', () {
      final lessons = [
        _lesson('03 marzo 2025'),
        _lesson('10 agosto 2026'),
        _lesson('06 agosto 2026')
      ];
      expect(
          pickUpcoming(lessons, (l) => l.date, now: DateTime(2026, 8, 4))!.date, '06 agosto 2026');
    });

    test('falls back to the most recent one when the curriculum ran out', () {
      final classes = [_class('03 marzo 2025'), _class('17 marzo 2025')];
      expect(
        pickUpcoming(classes, (c) => c.date, now: DateTime(2026, 8, 4))!.date,
        '17 marzo 2025',
      );
    });

    test('a class dated today still counts as upcoming', () {
      final lessons = [_lesson('04 agosto 2026'), _lesson('11 agosto 2026')];
      expect(pickUpcoming(lessons, (l) => l.date, now: DateTime(2026, 8, 4, 23))!.date,
          '04 agosto 2026');
    });
  });
}
