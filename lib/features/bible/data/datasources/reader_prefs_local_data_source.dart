import 'package:shared_preferences/shared_preferences.dart';

const _speechRateKey = 'bible_speech_rate';
const _fontSizeKey = 'reader_font_size';
const _lastBookKey = 'reader_last_book';
const _lastChapterKey = 'reader_last_chapter';

/// Stores the reader's preferences so they survive leaving a chapter.
///
/// Picking the narration speed, the text size and the place you were reading
/// again on every visit is the difference between an app you read in and one
/// you re-set up each time.
class ReaderPrefsLocalDataSource {
  ReaderPrefsLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  double? readSpeechRate() => _prefs.getDouble(_speechRateKey);

  Future<void> writeSpeechRate(double rate) => _prefs.setDouble(_speechRateKey, rate);

  double? readFontSize() => _prefs.getDouble(_fontSizeKey);

  Future<void> writeFontSize(double size) => _prefs.setDouble(_fontSizeKey, size);

  /// The last place the reader had open, or `null` if they have never opened
  /// a book. A stored chapter of `0` means the whole book was being shown.
  ({String book, int? chapter})? readLastPosition() {
    final book = _prefs.getString(_lastBookKey);
    if (book == null || book.isEmpty) return null;

    final chapter = _prefs.getInt(_lastChapterKey);
    return (book: book, chapter: chapter == null || chapter <= 0 ? null : chapter);
  }

  Future<void> writeLastPosition(String book, int? chapter) async {
    await _prefs.setString(_lastBookKey, book);
    await _prefs.setInt(_lastChapterKey, chapter ?? 0);
  }
}
