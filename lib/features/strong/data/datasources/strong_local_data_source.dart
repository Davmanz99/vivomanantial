import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/utils/text_normalizer.dart';

/// Reads the bundled Strong's assets.
///
/// The source data ships as two SQLite modules; `tool/build_strong_assets.py`
/// flattens them into plain files instead, so the feature needs no database
/// plugin and works the same on every platform the app builds for — Windows
/// desktop included, where `sqflite` would need a separate FFI backend.
class StrongLocalDataSource {
  /// One shard of the dictionary, as raw JSON.
  Future<String> loadDictionaryShard(String shard) {
    return _load('assets/strong/dict/$shard.json');
  }

  /// The tagged Reina-Valera 1909 text of one book.
  ///
  /// Not cached by the bundle: at 7 MB across 66 books, holding onto every
  /// book a reader passes through would cost more than re-reading the one
  /// they are actually looking at. [StrongRepositoryImpl] keeps the current
  /// book instead.
  Future<String> loadBook(String book) {
    return _load('assets/strong/libros/${slugify(book)}.txt', cache: false);
  }

  /// The search index over the whole dictionary.
  Future<String> loadIndex() => _load('assets/strong/index.txt');

  Future<String> _load(String assetPath, {bool cache = true}) async {
    try {
      return await rootBundle.loadString(assetPath, cache: cache);
    } catch (e) {
      throw AssetLoadException(assetPath, e);
    }
  }
}
