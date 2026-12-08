/// Whether one chapter is marked read, and when that last changed.
///
/// An unmarked chapter is kept as a mark with [read] false rather than
/// dropped, once it has ever been touched. That is what lets two devices
/// agree: without it, a chapter cleared on the phone would come straight
/// back from the tablet that still had it, because "missing" can't be told
/// apart from "never synced".
class ChapterMark {
  const ChapterMark({
    required this.book,
    required this.chapter,
    required this.read,
    required this.updatedAt,
  });

  final String book;
  final int chapter;
  final bool read;

  /// When the reader made this change, on their own device's clock — not
  /// when it reached the server — so a change made offline keeps its place
  /// in line when it finally syncs.
  final DateTime updatedAt;

  /// Same `Libro|capítulo` shape the reader and the progress counters use.
  String get key => chapterMarkKey(book, chapter);

  Map<String, dynamic> toJson() => {
        'b': book,
        'c': chapter,
        'r': read,
        't': updatedAt.toUtc().toIso8601String(),
      };

  /// Null for a record that can't be read back; one bad entry must not take
  /// the rest of the reader's progress with it.
  static ChapterMark? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final book = json['b'];
    final chapter = json['c'];
    final read = json['r'];
    final updatedAt = DateTime.tryParse(json['t'] as String? ?? '');
    if (book is! String || book.isEmpty || chapter is! int || read is! bool || updatedAt == null) {
      return null;
    }
    return ChapterMark(book: book, chapter: chapter, read: read, updatedAt: updatedAt);
  }
}

String chapterMarkKey(String book, int chapter) => '$book|$chapter';

/// Combines two sets of marks: for every chapter, the most recent change
/// wins, wherever it was made.
///
/// On an exact tie [preferred] is kept — the caller passes the device's own
/// marks there, so a sync that brings back what this device already sent
/// changes nothing.
Map<String, ChapterMark> mergeChapterMarks(
  Map<String, ChapterMark> preferred,
  Iterable<ChapterMark> other,
) {
  final merged = {...preferred};
  for (final mark in other) {
    final mine = merged[mark.key];
    if (mine == null || mark.updatedAt.isAfter(mine.updatedAt)) {
      merged[mark.key] = mark;
    }
  }
  return merged;
}
