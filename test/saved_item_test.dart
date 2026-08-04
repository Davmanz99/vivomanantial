import 'package:flutter_test/flutter_test.dart';
import 'package:vivo_manantial/features/favorites/domain/entities/saved_item.dart';
import 'package:vivo_manantial/features/favorites/domain/saved_verse.dart';

void main() {
  group('SavedItem', () {
    test('survives a JSON round trip', () {
      final original = SavedItem(
        type: SavedItemType.hymn,
        id: '312',
        title: 'Himno 312 · Título',
        route: '/hymnal/312',
        savedAt: DateTime(2026, 8, 3, 10, 30),
        subtitle: 'Un subtítulo',
      );

      final restored = SavedItem.tryFromJson(original.toJson());

      expect(restored, isNotNull);
      expect(restored!.key, original.key);
      expect(restored.title, original.title);
      expect(restored.route, original.route);
      expect(restored.subtitle, original.subtitle);
      expect(restored.savedAt, original.savedAt);
    });

    test('rejects a record with an unknown type instead of throwing', () {
      final json = {
        'type': 'sermon',
        'id': '1',
        'title': 'T',
        'route': '/x',
        'savedAt': '2026-08-03T00:00:00.000',
      };

      expect(SavedItem.tryFromJson(json), isNull);
    });

    test('rejects a record missing a required field', () {
      expect(SavedItem.tryFromJson({'type': 'hymn', 'id': '1'}), isNull);
    });

    test('keys never collide across types that share an id', () {
      final hymn = SavedItem(
        type: SavedItemType.hymn,
        id: '23',
        title: 'Himno 23',
        route: '/hymnal/23',
        savedAt: DateTime(2026),
      );
      final lesson = SavedItem(
        type: SavedItemType.lesson,
        id: '23',
        title: 'Lección 23',
        route: '/lessons/23',
        savedAt: DateTime(2026),
      );

      expect(hymn.key, isNot(lesson.key));
    });
  });

  group('savedVerse', () {
    test('builds the same id regardless of where the verse was saved from', () {
      final fromReader = savedVerse(book: 'Salmos', chapter: 23, number: 1, text: 'Jehová…');
      final fromDailyCard = savedVerse(book: 'Salmos', chapter: 23, number: 1, text: 'Jehová…');

      expect(fromReader.key, fromDailyCard.key);
    });

    test('routes to the verse itself, with the book name encoded', () {
      final item = savedVerse(book: '1 Corintios', chapter: 13, number: 4, text: 'El amor…');

      expect(item.route, '/bible/1%20Corintios?chapter=13&verse=4');
    });

    test('puts the anchor back into an entry saved before the reader had one', () {
      final old = SavedItem(
        type: SavedItemType.verse,
        id: 'Salmos|23|1',
        title: 'Salmos 23:1',
        route: '/bible/Salmos?chapter=23',
        savedAt: DateTime(2026, 8, 3),
      );

      expect(restoreVerseAnchor(old).route, '/bible/Salmos?chapter=23&verse=1');
    });

    test('leaves entries that are not verses alone', () {
      final hymn = SavedItem(
        type: SavedItemType.hymn,
        id: '312',
        title: 'Himno 312',
        route: '/hymnal/312',
        savedAt: DateTime(2026, 8, 3),
      );

      expect(restoreVerseAnchor(hymn).route, '/hymnal/312');
    });

    test('truncates a long verse for the preview but keeps the full body', () {
      final long = 'a' * 300;
      final item = savedVerse(book: 'Salmos', chapter: 119, number: 1, text: long);

      expect(item.subtitle!.length, lessThan(long.length));
      expect(item.subtitle, endsWith('…'));
      expect(item.body, long);
    });
  });
}
