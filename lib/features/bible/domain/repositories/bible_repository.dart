import '../entities/bible_verse.dart';
import '../verse_search.dart';

abstract class BibleRepository {
  /// Returns the verses of [book], optionally restricted to a single
  /// [chapter].
  Future<List<BibleVerse>> getVerses(String book, {int? chapter});

  /// Reads all 66 books and folds them into the form the word search
  /// compares against.
  ///
  /// Deliberately one call rather than a per-book stream: the index is only
  /// useful whole — a search that has read as far as Rut would quietly miss
  /// the verse being looked for, which is worse than waiting for it.
  Future<VerseSearchIndex> buildSearchIndex();
}
