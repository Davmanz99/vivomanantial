import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/strong_local_data_source.dart';
import '../../data/repositories/strong_repository_impl.dart';
import '../../domain/entities/strong_entry.dart';
import '../../domain/entities/strong_index_entry.dart';
import '../../domain/entities/tagged_verse.dart';
import '../../domain/repositories/strong_repository.dart';

/// Which verse's tagged words to load. A record so the family key compares by
/// value — the same verse asked for twice is one request, not two.
typedef StrongVerseRef = ({String book, int chapter, int verse});

/// Deliberately not `autoDispose`: the repository is where the parsed shards
/// and the current book live, and dropping it between two lookups would throw
/// away exactly the caches that make following a cross-reference instant.
final strongRepositoryProvider = Provider<StrongRepository>((ref) {
  return StrongRepositoryImpl(StrongLocalDataSource());
});

/// The tagged words behind one verse. `null` when the 1909 text has no verse
/// with that number, which the page reports rather than treating as an error.
final strongVerseProvider =
    FutureProvider.autoDispose.family<TaggedVerse?, StrongVerseRef>((ref, verse) {
  return ref.watch(strongRepositoryProvider).getVerse(
        book: verse.book,
        chapter: verse.chapter,
        verse: verse.verse,
      );
});

/// One dictionary entry. `null` for a number the dictionary doesn't define.
final strongEntryProvider =
    FutureProvider.autoDispose.family<StrongEntry?, String>((ref, code) {
  return ref.watch(strongRepositoryProvider).getEntry(code);
});

/// Every entry reduced to a searchable line, for the dictionary screen.
final strongIndexProvider = FutureProvider.autoDispose<List<StrongIndexEntry>>((ref) {
  return ref.watch(strongRepositoryProvider).getIndex();
});
