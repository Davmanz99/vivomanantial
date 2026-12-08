import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/core/utils/date_utils.dart';
import 'package:vivo_manantial/features/expositor/presentation/pages/expositor_list_page.dart';
import 'package:vivo_manantial/features/lessons/presentation/pages/lesson_list_page.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/shared/widgets/content_row.dart';

/// Drives the real list pages against the bundled content: opening either one
/// must skip the months already closed, with the archive one tap away and
/// reading most-recent-first.
///
/// The pages read the real clock, so these assert on relationships between the
/// rendered dates rather than on fixed ones that would age into failures.
Future<void> _pumpList(WidgetTester tester, Widget page) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  // Same trick as detail_routing_test: warm the bundle with real I/O first,
  // because `pump`'s fake clock cannot advance a real asset read.
  await tester.runAsync(() async {
    await rootBundle.loadString('assets/data/lessons.json');
    await rootBundle.loadString('assets/data/expositor_classes.json');
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(home: page),
    ),
  );

  for (var attempt = 0; attempt < 25; attempt++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) return;
  }
}

/// Dates of the rows currently built, in the order they appear. Every row
/// subtitle leads with the date, followed by the reading.
List<DateTime> _visibleDates(WidgetTester tester) {
  return tester
      .widgetList<ContentRow>(find.byType(ContentRow))
      .map((row) => parseSpanishDate(row.subtitle!.split(' · ').first))
      .whereType<DateTime>()
      .toList();
}

/// The cut the pages apply: anything before the month in course is archived.
DateTime get _startOfMonth {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
}

void main() {
  testWidgets('Temario opens on the month in course, not on a closed one', (tester) async {
    await _pumpList(tester, const LessonListPage());

    final dates = _visibleDates(tester);
    expect(dates, isNotEmpty);
    for (final date in dates) {
      expect(date.isBefore(_startOfMonth), isFalse,
          reason: '$date es de un mes cerrado y no debería listarse');
    }
    expect(find.text('Clases pasadas'), findsNothing);
  });

  testWidgets('the archive lists closed months, most recent first', (tester) async {
    await _pumpList(tester, const LessonListPage());

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    final dates = _visibleDates(tester);
    expect(dates.length, greaterThan(1));
    for (final date in dates) {
      expect(date.isBefore(_startOfMonth), isTrue, reason: '$date es del mes en curso');
    }
    // Strictly descending: each row is older than the one above it.
    for (var i = 1; i < dates.length; i++) {
      expect(dates[i].isBefore(dates[i - 1]), isTrue,
          reason: '${dates[i]} debería ir después de ${dates[i - 1]}');
    }
    // The chip is what tells the reader where they are, and taps back out.
    expect(find.text('Clases pasadas'), findsOneWidget);
  });

  testWidgets('dismissing the chip returns to the current curriculum', (tester) async {
    await _pumpList(tester, const LessonListPage());

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    // The chip's delete affordance carries the Material tooltip rather than a
    // stable icon, so that is what identifies it.
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Clases pasadas'), findsNothing);
    for (final date in _visibleDates(tester)) {
      expect(date.isBefore(_startOfMonth), isFalse);
    }
  });

  testWidgets('Expositor gets the same split and the same ordering', (tester) async {
    await _pumpList(tester, const ExpositorListPage());

    for (final date in _visibleDates(tester)) {
      expect(date.isBefore(_startOfMonth), isFalse);
    }

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    final dates = _visibleDates(tester);
    expect(dates.length, greaterThan(1));
    for (var i = 1; i < dates.length; i++) {
      expect(dates[i].isBefore(dates[i - 1]), isTrue);
    }
    expect(dates.first.isBefore(_startOfMonth), isTrue);
  });
}
