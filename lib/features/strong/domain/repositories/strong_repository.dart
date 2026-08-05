import '../entities/strong_entry.dart';
import '../entities/strong_index_entry.dart';
import '../entities/tagged_verse.dart';

abstract class StrongRepository {
  /// The dictionary entry for a canonical code, or `null` when the number is
  /// tagged in the text but absent from the dictionary — which happens for a
  /// single word in the whole Bible, but has to be survivable.
  Future<StrongEntry?> getEntry(String code);

  /// The tagged words of one verse, or `null` where the 1909 text divides
  /// the verses differently from the one the reader is showing.
  Future<TaggedVerse?> getVerse({
    required String book,
    required int chapter,
    required int verse,
  });

  /// Every entry, reduced to what searching needs.
  Future<List<StrongIndexEntry>> getIndex();
}
