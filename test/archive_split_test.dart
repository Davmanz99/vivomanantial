import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/core/utils/date_utils.dart';

/// The lists hide months that are over so the month in course is what opens.
/// These pin the cut down, including the day it rolls over and the case that
/// would otherwise leave a reader staring at an empty screen.
void main() {
  String dateOf(String date) => date;

  group('isPastMonth', () {
    test('a class already given this month is still listed', () {
      expect(isPastMonth('03 agosto 2026', now: DateTime(2026, 8, 25)), isFalse);
    });

    test('the first of the month does not archive the rest of it', () {
      expect(isPastMonth('31 agosto 2026', now: DateTime(2026, 8, 1)), isFalse);
    });

    test('last month is archived', () {
      expect(isPastMonth('27 julio 2026', now: DateTime(2026, 8, 1)), isTrue);
    });

    test('the whole month rolls over at once', () {
      expect(isPastMonth('03 agosto 2026', now: DateTime(2026, 8, 31)), isFalse);
      expect(isPastMonth('03 agosto 2026', now: DateTime(2026, 9, 1)), isTrue);
    });

    test('december rolls into the next year without wrapping', () {
      expect(isPastMonth('28 diciembre 2026', now: DateTime(2026, 12, 31)), isFalse);
      expect(isPastMonth('28 diciembre 2026', now: DateTime(2027, 1, 1)), isTrue);
    });

    test('an unparseable date is left in plain sight, not archived', () {
      expect(isPastMonth('ayer por la tarde', now: DateTime(2026, 8, 25)), isFalse);
    });
  });

  group('splitPastMonths', () {
    test('the month in course stays whole, earlier months are archived', () {
      final split = splitPastMonths(
        ['27 julio 2026', '03 agosto 2026', '10 agosto 2026', '07 septiembre 2026'],
        dateOf,
        now: DateTime(2026, 8, 25),
      );

      expect(split.current, ['03 agosto 2026', '10 agosto 2026', '07 septiembre 2026']);
      expect(split.archived, ['27 julio 2026']);
    });

    test('once the month turns, all of it moves at once', () {
      final split = splitPastMonths(
        ['27 julio 2026', '03 agosto 2026', '10 agosto 2026', '07 septiembre 2026'],
        dateOf,
        now: DateTime(2026, 9, 1),
      );

      expect(split.current, ['07 septiembre 2026']);
      // Most recent first — the reverse of the source order.
      expect(split.archived, ['10 agosto 2026', '03 agosto 2026', '27 julio 2026']);
    });

    test('with the whole curriculum behind us the archive stands in for it', () {
      final split = splitPastMonths(
        ['03 agosto 2026', '10 agosto 2026'],
        dateOf,
        now: DateTime(2030, 1, 1),
      );

      // Standing in for the current list, so it keeps the source order rather
      // than flipping to the archive's most-recent-first.
      expect(split.current, ['03 agosto 2026', '10 agosto 2026']);
      expect(split.archived, isEmpty);
    });

    test('the sides run in opposite directions', () {
      final split = splitPastMonths(
        ['01 junio 2026', '07 septiembre 2026', '27 julio 2026', '05 octubre 2026'],
        dateOf,
        now: DateTime(2026, 8, 25),
      );

      expect(split.current, ['07 septiembre 2026', '05 octubre 2026']);
      expect(split.archived, ['27 julio 2026', '01 junio 2026']);
    });
  });
}
