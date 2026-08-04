import '../entities/bible_verse.dart';

abstract class BibleRepository {
  /// Returns the verses of [book], optionally restricted to a single
  /// [chapter].
  Future<List<BibleVerse>> getVerses(String book, {int? chapter});
}
