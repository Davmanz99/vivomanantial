import 'dart:convert' show LineSplitter;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/core/utils/bible_verse_parser.dart';
import 'package:vivo_manantial/core/utils/text_normalizer.dart';
import 'package:vivo_manantial/features/bible/domain/bible_books.dart';

Future<List<ParsedVerseLine>> _load(String book, {int? chapter}) async {
  final raw = await rootBundle.loadString('assets/libros/${slugify(book)}.txt');
  return parseBibleVerseLines(raw, chapter: chapter);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseBibleVerseLines', () {
    test('accepts a line whether or not it ends in a comma', () {
      final lines = parseBibleVerseLines(
        "(1, 1, 1, 'con coma'),\n(1, 1, 2, 'sin coma')",
      );

      expect(lines.map((line) => line.number), [1, 2]);
      expect(lines.last.text, 'sin coma');
    });

    // Every bundled book closes its last verse with `')` and no trailing
    // comma, so a pattern that demanded one silently dropped 66 verses.
    test('keeps the last verse of Apocalipsis', () async {
      final chapter = await _load('Apocalipsis', chapter: 22);

      expect(chapter.length, 21);
      expect(chapter.last.number, 21);
      expect(chapter.last.text, startsWith('La gracia de nuestro Señor Jesucristo'));
    });

    test('keeps the last verse of Judas', () async {
      final chapter = await _load('Judas', chapter: 1);

      expect(chapter.length, 25);
      expect(chapter.last.number, 25);
      expect(chapter.last.text, endsWith('Amén.'));
    });

    test('no book loses a line of its text', () async {
      for (final book in bibleBooks) {
        final raw = await rootBundle.loadString('assets/libros/${slugify(book)}.txt');

        // Every non-blank line in these files is one verse, so anything the
        // parser drops shows up as a shortfall here.
        final written = const LineSplitter()
            .convert(raw)
            .where((line) => line.trim().isNotEmpty)
            .length;

        expect(
          parseBibleVerseLines(raw).length,
          written,
          reason: '$book: el archivo trae $written versículos',
        );
      }
    });
  });
}
