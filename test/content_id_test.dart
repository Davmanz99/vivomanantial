import 'package:flutter_test/flutter_test.dart';
import 'package:vivo_manantial/core/utils/content_id.dart';

void main() {
  group('contentId', () {
    test('derives an ISO id from the Spanish date', () {
      expect(
        contentId(date: '03 marzo 2025', title: 'Cualquier título', index: 0),
        '2025-03-03',
      );
    });

    test('pads single-digit days and months', () {
      expect(contentId(date: '5 enero 2026', title: 'X', index: 0), '2026-01-05');
    });

    test('is stable when the item moves in the list', () {
      final first = contentId(date: '10 marzo 2025', title: 'X', index: 3);
      final second = contentId(date: '10 marzo 2025', title: 'X', index: 41);
      expect(first, second);
    });

    test('falls back to a slug when the date cannot be parsed', () {
      expect(
        contentId(date: 'sin fecha', title: 'HOMOSEXUALIDAD, ¿ENFERMEDAD O EXTRAVÍO?', index: 0),
        'homosexualidad-enfermedad-o-extravio',
      );
    });

    test('falls back to the index when neither date nor title is usable', () {
      expect(contentId(date: '', title: '¿?', index: 7), 'item-7');
    });
  });
}
