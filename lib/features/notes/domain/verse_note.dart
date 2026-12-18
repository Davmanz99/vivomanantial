import '../../bible/domain/bible_books.dart';
import 'entities/note.dart';

/// The verse a note was written on.
typedef VerseRef = ({String book, int chapter, int verse});

const _prefix = 'verse#';

/// The longest chapter, Psalm 119.
const _mostVerses = 176;

/// The key of the note on a verse, in the `type#id` shape the saved list uses.
String verseNoteKey(VerseRef at) => '$_prefix${at.book}|${at.chapter}|${at.verse}';

/// The verse behind a note's key, or `null` for the notes of a class or of a
/// whole chapter.
VerseRef? verseOfNoteKey(String key) {
  if (!key.startsWith(_prefix)) return null;
  final parts = key.substring(_prefix.length).split('|');
  if (parts.length != 3 || !bibleBooks.contains(parts[0])) return null;
  final chapter = int.tryParse(parts[1]);
  final verse = int.tryParse(parts[2]);
  if (chapter == null || chapter < 1 || chapter > chapterCountOf(parts[0])) return null;
  if (verse == null || verse < 1 || verse > _mostVerses) return null;
  return (book: parts[0], chapter: chapter, verse: verse);
}

/// A note on a verse, with the verse already told apart from the text.
class VerseNote {
  const VerseNote(this.at, this.text);

  final VerseRef at;
  final String text;

  String get label => '${at.book} ${at.chapter}:${at.verse}';
  String get chapterLabel => '${at.book} ${at.chapter}';

  static VerseNote? of(Note note) {
    final at = verseOfNoteKey(note.contentKey);
    return at == null ? null : VerseNote(at, note.text);
  }

  /// The order of the Bible.
  static int compare(VerseNote a, VerseNote b) {
    final byBook = bibleBooks.indexOf(a.at.book).compareTo(bibleBooks.indexOf(b.at.book));
    if (byBook != 0) return byBook;
    final byChapter = a.at.chapter.compareTo(b.at.chapter);
    return byChapter != 0 ? byChapter : a.at.verse.compareTo(b.at.verse);
  }
}

/// What a note says once [received] joins what was [written] there before:
/// neither text is lost, and receiving the same note twice changes nothing.
String mergeNoteText(String? written, String received) {
  if (written == null || written.trim().isEmpty) return received;
  return written.contains(received) ? written : '$written\n\n$received';
}
