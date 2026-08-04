import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/datasources/bible_local_data_source.dart';
import '../../data/datasources/reader_prefs_local_data_source.dart';
import '../../data/repositories/bible_repository_impl.dart';
import '../../domain/entities/bible_verse.dart';
import '../../domain/repositories/bible_repository.dart';

final bibleRepositoryProvider = Provider<BibleRepository>((ref) {
  return BibleRepositoryImpl(BibleLocalDataSource());
});

final readerPrefsProvider = Provider<ReaderPrefsLocalDataSource>((ref) {
  return ReaderPrefsLocalDataSource(ref.watch(sharedPreferencesProvider));
});

/// Where the reader last had a book open.
typedef ReadingPosition = ({String book, int? chapter});

/// Every verse of a book, loaded and parsed once.
///
/// The reader slices this in memory rather than asking for one chapter at a
/// time: the data source reads the whole file either way, so a per-chapter
/// provider re-read and re-parsed up to 267 KB of text on every chapter
/// change — which is exactly what the prev/next buttons now do repeatedly.
///
/// `autoDispose` so leaving the book releases it; browsing all 66 books
/// would otherwise pin the whole Bible in memory as parsed objects.
final bibleBookProvider = FutureProvider.autoDispose.family<List<BibleVerse>, String>((ref, book) {
  return ref.watch(bibleRepositoryProvider).getVerses(book);
});

/// The last place the reader was, so the home screen can offer to continue.
final readingPositionProvider =
    NotifierProvider<ReadingPositionController, ReadingPosition?>(ReadingPositionController.new);

class ReadingPositionController extends Notifier<ReadingPosition?> {
  @override
  ReadingPosition? build() => ref.watch(readerPrefsProvider).readLastPosition();

  void record(String book, int? chapter) {
    if (state?.book == book && state?.chapter == chapter) return;
    state = (book: book, chapter: chapter);
    ref.read(readerPrefsProvider).writeLastPosition(book, chapter);
  }
}

/// Body text size for scripture and hymn lyrics.
///
/// Deliberately shared by both readers: someone who needs larger type for a
/// psalm needs it for a hymn too. It also replaces the per-screen `_fontSize`
/// fields, which reset to the default every time the page was rebuilt.
final readerFontSizeProvider =
    NotifierProvider<ReaderFontSizeController, double>(ReaderFontSizeController.new);

class ReaderFontSizeController extends Notifier<double> {
  static const defaultSize = 17.0;
  static const minSize = 14.0;
  static const maxSize = 32.0;

  @override
  double build() {
    final stored = ref.watch(readerPrefsProvider).readFontSize();
    return (stored ?? defaultSize).clamp(minSize, maxSize);
  }

  void increase() => _set(state + 2);

  void decrease() => _set(state - 2);

  void _set(double size) {
    final clamped = size.clamp(minSize, maxSize);
    if (clamped == state) return;
    state = clamped;
    ref.read(readerPrefsProvider).writeFontSize(clamped);
  }
}
