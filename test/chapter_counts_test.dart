import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/core/utils/bible_verse_parser.dart';
import 'package:vivo_manantial/core/utils/text_normalizer.dart';
import 'package:vivo_manantial/features/bible/domain/bible_books.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every book has a chapter count', () {
    for (final book in bibleBooks) {
      expect(bibleChapterCounts[book], isNotNull, reason: 'falta $book');
      expect(chapterCountOf(book), greaterThan(0), reason: '$book quedó en cero');
    }
    expect(bibleChapterCounts.length, bibleBooks.length);
  });

  test('the whole Bible adds up to 1189 chapters', () {
    expect(totalBibleChapters, 1189);
  });

  // The chapter grid draws one cell per counted chapter, so a count that
  // outran the bundled text would offer a chapter that opens empty.
  test('each count matches the bundled book text', () async {
    for (final book in bibleBooks) {
      final raw = await rootBundle.loadString('assets/libros/${slugify(book)}.txt');
      final lines = parseBibleVerseLines(raw);

      expect(lines, isNotEmpty, reason: '$book no tiene versículos');

      var maxChapter = 0;
      for (final line in lines) {
        if (line.chapter > maxChapter) maxChapter = line.chapter;
      }

      expect(
        chapterCountOf(book),
        maxChapter,
        reason: '$book: la tabla dice ${chapterCountOf(book)} y el texto tiene $maxChapter',
      );
    }
  });
}
