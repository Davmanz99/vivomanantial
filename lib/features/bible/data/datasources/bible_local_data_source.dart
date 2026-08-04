import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/utils/bible_verse_parser.dart';
import '../../../../core/utils/text_normalizer.dart';

class BibleLocalDataSource {
  Future<List<ParsedVerseLine>> loadBookVerses(String book, {int? chapter}) async {
    final assetPath = 'assets/libros/${slugify(book)}.txt';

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
}
