import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/datasources/read_chapters_local_data_source.dart';
import '../../domain/bible_books.dart';

final readChaptersDataSourceProvider = Provider<ReadChaptersLocalDataSource>((ref) {
  return ReadChaptersLocalDataSource(ref.watch(sharedPreferencesProvider));
});

/// Builds the storage key for a chapter. Kept in one place because the
/// reader, the chapter grid and the progress counters all have to agree on
/// it exactly.
String readChapterKey(String book, int chapter) => '$book|$chapter';

final readChaptersProvider =
    NotifierProvider<ReadChaptersController, Set<String>>(ReadChaptersController.new);

/// Tracks which chapters have been read.
///
/// This is what the reading plan is built from: rather than asking the reader
/// to enrol in a schedule and then tracking it separately, progress is simply
/// what they have actually read. Marking is explicit — opening a chapter is
/// not the same as reading it, and a plan that inflates itself is worthless.
class ReadChaptersController extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.watch(readChaptersDataSourceProvider).readAll();

  bool isRead(String book, int chapter) => state.contains(readChapterKey(book, chapter));

  /// Marks the chapter read if it wasn't, clears it if it was. Returns the
  /// resulting state so the caller can word its confirmation.
  bool toggle(String book, int chapter) {
    final key = readChapterKey(book, chapter);
    final next = {...state};
    final nowRead = next.add(key);
    if (!nowRead) next.remove(key);

    state = next;
    ref.read(readChaptersDataSourceProvider).writeAll(next);
    return nowRead;
  }

  /// Clears every chapter of [book] — the way to undo a book marked by
  /// mistake without tapping through it chapter by chapter.
  void clearBook(String book) {
    final prefix = '$book|';
    final next = state.where((key) => !key.startsWith(prefix)).toSet();
    state = next;
    ref.read(readChaptersDataSourceProvider).writeAll(next);
  }
}

/// How many chapters of a book have been read.
final bookProgressProvider = Provider.family<int, String>((ref, book) {
  final prefix = '$book|';
  return ref.watch(readChaptersProvider).where((key) => key.startsWith(prefix)).length;
});

/// A single book's progress.
///
/// This is the unit the app reports in, rather than the whole Bible: 6 of 28
/// chapters of Mateo is a number a reader can act on, while the same effort
/// expressed against 1189 chapters reads as almost nothing and discourages
/// the very habit the plan exists to build.
typedef BookSummary = ({int read, int total, double fraction, bool isComplete});

final bookSummaryProvider = Provider.family<BookSummary, String>((ref, book) {
  final total = chapterCountOf(book);
  final read = ref.watch(bookProgressProvider(book)).clamp(0, total);

  return (
    read: read,
    total: total,
    fraction: total == 0 ? 0 : read / total,
    isComplete: total > 0 && read >= total,
  );
});

/// Formats a fraction as a whole percentage. Books are small enough that a
/// single chapter always moves it by at least a point, so no decimals.
String formatPercent(double fraction) => '${(fraction * 100).round()}%';

/// Whole-Bible progress, which is what the plan card reports.
///
/// Carries [remaining] alongside [read] because "how much is left" is the
/// question a reader actually asks — a percentage of 1189 chapters is too
/// abstract to feel like anything on its own.
typedef ReadingSummary = ({int read, int total, int remaining, double fraction});

final readingSummaryProvider = Provider<ReadingSummary>((ref) {
  final total = totalBibleChapters;
  // Clamped because a chapter key left over from an older build — a renamed
  // book, say — must never push the count past the total or negative.
  final read = ref.watch(readChaptersProvider).length.clamp(0, total);

  return (
    read: read,
    total: total,
    remaining: total - read,
    fraction: total == 0 ? 0 : read / total,
  );
});
