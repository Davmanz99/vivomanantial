import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/chapter_mark.dart';

/// Where builds before accounts kept progress: a bare list of `Libro|capítulo`
/// keys, with no dates and no record of chapters that were cleared.
const _legacyReadChaptersKey = 'bible_read_chapters';

const _chapterMarksKey = 'bible_chapter_marks_v2';

/// Stands in for "when" on chapters marked before marks carried a date.
/// Old enough that any real change made since — on this device or another —
/// wins over it, yet a chapter nobody touched elsewhere stays read.
final legacyMarkTime = DateTime.utc(2000);

/// Persists the reader's chapter marks on the device.
///
/// The whole Bible is 1189 chapters, so even a reader who has touched every
/// one holds a list small enough to rewrite wholesale on every change.
class ReadChaptersLocalDataSource {
  ReadChaptersLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  Map<String, ChapterMark> readAll() {
    final stored = _prefs.getString(_chapterMarksKey);
    if (stored != null) return _decode(stored);
    return _migrateLegacy();
  }

  Future<void> writeAll(Map<String, ChapterMark> marks) => _prefs.setString(
        _chapterMarksKey,
        jsonEncode([for (final mark in marks.values) mark.toJson()]),
      );

  Map<String, ChapterMark> _decode(String stored) {
    try {
      final list = jsonDecode(stored);
      if (list is! List) return {};
      return {
        for (final mark in list.map(ChapterMark.tryFromJson).whereType<ChapterMark>())
          mark.key: mark,
      };
    } on FormatException {
      return {};
    }
  }

  /// Carries an install's progress over from the old list, once.
  ///
  /// The old key is left in place: it costs nothing, and an older build put
  /// back on the device still finds the progress it knew.
  Map<String, ChapterMark> _migrateLegacy() {
    final legacy = _prefs.getStringList(_legacyReadChaptersKey);
    if (legacy == null || legacy.isEmpty) return {};

    final marks = <String, ChapterMark>{};
    for (final key in legacy) {
      final separator = key.lastIndexOf('|');
      if (separator <= 0) continue;
      final chapter = int.tryParse(key.substring(separator + 1));
      if (chapter == null) continue;
      final mark = ChapterMark(
        book: key.substring(0, separator),
        chapter: chapter,
        read: true,
        updatedAt: legacyMarkTime,
      );
      marks[mark.key] = mark;
    }
    writeAll(marks);
    return marks;
  }
}
