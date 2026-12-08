import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/datasources/read_chapters_local_data_source.dart';
import '../../data/datasources/reading_progress_remote_data_source.dart';
import '../../data/repositories/reading_progress_repository_impl.dart';
import '../../domain/bible_books.dart';
import '../../domain/entities/chapter_mark.dart';
import '../../domain/repositories/reading_progress_repository.dart';

final readingProgressRepositoryProvider = Provider<ReadingProgressRepository>((ref) {
  final local = ReadChaptersLocalDataSource(ref.watch(sharedPreferencesProvider));
  if (!ref.watch(supabaseReadyProvider)) return ReadingProgressRepositoryImpl(local);
  return ReadingProgressRepositoryImpl(
    local,
    ReadingProgressRemoteDataSource(Supabase.instance.client),
  );
});

/// Builds the storage key for a chapter. Kept in one place because the
/// reader, the chapter grid and the progress counters all have to agree on
/// it exactly.
String readChapterKey(String book, int chapter) => chapterMarkKey(book, chapter);

final readChaptersProvider =
    NotifierProvider<ReadChaptersController, Set<String>>(ReadChaptersController.new);

/// Tracks which chapters have been read.
///
/// This is what the reading plan is built from: rather than asking the reader
/// to enrol in a schedule and then tracking it separately, progress is simply
/// what they have actually read. Marking is explicit — opening a chapter is
/// not the same as reading it, and a plan that inflates itself is worthless.
///
/// The state is the set of read chapter keys, straight from the device, so
/// marking never waits on the network. When someone is signed in, every
/// change is also sent to their account, and on signing in (or launching
/// signed in) the device and the account are brought in line: for each
/// chapter the most recent change wins, wherever it was made.
class ReadChaptersController extends Notifier<Set<String>> {
  /// Every chapter ever touched, unmarked ones included — see [ChapterMark].
  Map<String, ChapterMark> _marks = {};

  bool _disposed = false;

  ReadingProgressRepository get _repository => ref.read(readingProgressRepositoryProvider);

  @override
  Set<String> build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    _marks = ref.watch(readingProgressRepositoryProvider).load();

    ref.listen(authUserProvider, (previous, next) {
      if (next != null && next.id != previous?.id) unawaited(_syncWith(next.id));
    }, fireImmediately: true);

    return _readKeys(_marks);
  }

  bool isRead(String book, int chapter) => state.contains(readChapterKey(book, chapter));

  /// Marks the chapter read if it wasn't, clears it if it was. Returns the
  /// resulting state so the caller can word its confirmation.
  bool toggle(String book, int chapter) {
    final nowRead = !isRead(book, chapter);
    _change([
      ChapterMark(book: book, chapter: chapter, read: nowRead, updatedAt: DateTime.now()),
    ]);
    return nowRead;
  }

  /// Clears every chapter of [book] — the way to undo a book marked by
  /// mistake without tapping through it chapter by chapter.
  void clearBook(String book) {
    final now = DateTime.now();
    _change([
      for (final mark in _marks.values)
        if (mark.book == book && mark.read)
          ChapterMark(book: book, chapter: mark.chapter, read: false, updatedAt: now),
    ]);
  }

  void _change(List<ChapterMark> changes) {
    if (changes.isEmpty) return;
    _apply({..._marks, for (final mark in changes) mark.key: mark});

    final user = ref.read(authUserProvider);
    if (user == null || !_repository.canSync) return;
    // Fire and forget: if this doesn't get through (offline, say), nothing
    // is lost — the next sync finds the device ahead and sends it then.
    unawaited(_repository.pushRemote(user.id, changes).catchError((Object error) {
      debugPrint('No se pudo enviar el progreso: $error');
    }));
  }

  void _apply(Map<String, ChapterMark> marks) {
    _marks = marks;
    state = _readKeys(marks);
    _repository.save(marks);
  }

  /// Brings the device and [userId]'s account in line with each other.
  Future<void> _syncWith(String userId) async {
    final repository = _repository;
    if (!repository.canSync) return;
    try {
      final remote = await repository.fetchRemote(userId);
      if (_disposed) return;

      // Merged into the marks as they are *now*, not as they were when the
      // fetch started: the reader may have marked a chapter meanwhile.
      final merged = mergeChapterMarks(_marks, remote);
      final remoteByKey = {for (final mark in remote) mark.key: mark};
      final behind = [
        for (final mark in merged.values)
          if (_isNewer(mark, remoteByKey[mark.key])) mark,
      ];

      _apply(merged);
      await repository.pushRemote(userId, behind);
    } catch (error) {
      debugPrint('No se pudo sincronizar el progreso: $error');
    }
  }

  static bool _isNewer(ChapterMark mark, ChapterMark? remote) =>
      remote == null ||
      mark.updatedAt.isAfter(remote.updatedAt) ||
      (!mark.updatedAt.isBefore(remote.updatedAt) && mark.read != remote.read);

  static Set<String> _readKeys(Map<String, ChapterMark> marks) =>
      {for (final mark in marks.values) if (mark.read) mark.key};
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
