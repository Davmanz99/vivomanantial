import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/utils/bible_verse_parser.dart';
import '../../../../core/utils/text_normalizer.dart';

class BibleLocalDataSource {
  Future<List<ParsedVerseLine>> loadBookVerses(String book, {int? chapter}) async {
    final assetPath = _assetPathOf(book);

    final String raw;
    try {
      raw = await rootBundle.loadString(assetPath);
    } catch (e) {
      throw AssetLoadException(assetPath, e);
    }

    try {
      return parseBibleVerseLines(raw, chapter: chapter);
    } catch (e) {
      throw ContentParseException(assetPath, e);
    }
  }

  /// Drops a book's raw text from the asset bundle's cache.
  ///
  /// The bundle never forgets a string on its own, so reading all 66 books to
  /// build the search index would otherwise pin the entire Bible in memory
  /// twice: once as the index that is actually being used, and once as the
  /// raw text it was parsed from. The reader re-reads a book from disk when
  /// it opens one, which is what it does on a cold start anyway.
  Future<void> evictBook(String book) async {
    rootBundle.evict(_assetPathOf(book));
  }

  String _assetPathOf(String book) => 'assets/libros/${slugify(book)}.txt';
}
