import '../../../core/utils/text_normalizer.dart';
import '../../bible/domain/bible_books.dart';

/// Where the study desk is open: a chapter, and the verse being studied.
class StudyPlace {
  const StudyPlace(this.book, this.chapter, [this.verse]);

  final String book;
  final int chapter;
  final int? verse;

  /// The book's position in the canon from 1, which is how the assets name it.
  int get bookNumber => bibleBooks.indexOf(book) + 1;

  String get chapterLabel => '$book $chapter';
  String get label => verse == null ? chapterLabel : '$chapterLabel:$verse';

  StudyPlace get nextChapter => _step(1);
  StudyPlace get previousChapter => _step(-1);

  bool get isFirst => bookNumber == 1 && chapter == 1;
  bool get isLast => bookNumber == bibleBooks.length && chapter == chapterCountOf(book);

  /// The neighbouring chapter, running on into the next book at either end.
  StudyPlace _step(int by) {
    final target = chapter + by;
    if (target >= 1 && target <= chapterCountOf(book)) return StudyPlace(book, target);

    final index = bookNumber - 1 + by;
    if (index < 0 || index >= bibleBooks.length) return this;
    final neighbour = bibleBooks[index];
    return StudyPlace(neighbour, by > 0 ? 1 : chapterCountOf(neighbour));
  }

  @override
  bool operator ==(Object other) =>
      other is StudyPlace &&
      other.book == book &&
      other.chapter == chapter &&
      other.verse == verse;

  @override
  int get hashCode => Object.hash(book, chapter, verse);

  @override
  String toString() => label;
}

/// Unpacks a `BBCCCVVV` code, or `null` when it names no chapter of the Bible.
StudyPlace? placeOfCode(int code) {
  final book = code ~/ 1000000;
  if (book < 1 || book > bibleBooks.length) return null;

  final name = bibleBooks[book - 1];
  final chapter = code ~/ 1000 % 1000;
  // A citation of a whole book ("Génesis") is written as chapter zero.
  if (chapter > chapterCountOf(name)) return null;
  final verse = code % 1000;
  return StudyPlace(name, chapter == 0 ? 1 : chapter, verse == 0 ? null : verse);
}

/// "Juan 3:16", "Juan 3:16–18" or "Juan 3:16–4:2", from two verse codes.
String passageLabel(int start, int end) {
  final from = placeOfCode(start);
  if (from == null) return '';
  final to = placeOfCode(end);
  if (to == null || to == from) return from.label;
  if (to.book != from.book) return '${from.label} – ${to.label}';
  if (to.chapter != from.chapter) return '${from.label}–${to.chapter}:${to.verse ?? 1}';
  return '${from.label}–${to.verse ?? from.verse}';
}

/// The usual abbreviations that are not simply the start of the name.
const _abbreviations = {
  'gn': 'Génesis',
  'dt': 'Deuteronomio',
  'jos': 'Josué',
  'jue': 'Jueces',
  'rt': 'Rut',
  'jb': 'Job',
  'pr': 'Proverbios',
  'cnt': 'Cantares',
  'jer': 'Jeremías',
  'lm': 'Lamentaciones',
  'dn': 'Daniel',
  'os': 'Oseas',
  'jl': 'Joel',
  'mi': 'Miqueas',
  'mal': 'Malaquías',
  'mt': 'Mateo',
  'mr': 'Marcos',
  'mc': 'Marcos',
  'lc': 'Lucas',
  'jn': 'Juan',
  'hch': 'Hechos',
  'ro': 'Romanos',
  'rm': 'Romanos',
  'fil': 'Filipenses',
  'flp': 'Filipenses',
  'flm': 'Filemón',
  'stg': 'Santiago',
  'jud': 'Judas',
  'ap': 'Apocalipsis',
  '1 jn': '1 Juan',
  '2 jn': '2 Juan',
  '3 jn': '3 Juan',
};

final _typedReference = RegExp(r'^([123]?)\s*([a-z]+)\.?\s*(\d+)?(?:\s*[:., ]\s*(\d+))?\s*$');

/// Reads a reference the way people type one — "jn 3 16", "1co 13",
/// "apocalipsis" — or `null` when it is something else, such as a word to
/// look for in the text.
StudyPlace? parseTypedReference(String typed) {
  final match = _typedReference.firstMatch(foldForSearch(typed.trim()));
  if (match == null) return null;

  final number = match.group(1)!;
  final word = match.group(2)!;
  final key = number.isEmpty ? word : '$number $word';
  final chapterText = match.group(3);

  var book = _abbreviations[key];
  if (book == null) {
    final candidates = bibleBooks.where((name) => foldForSearch(name).startsWith(key));
    final exact = candidates.where((name) => foldForSearch(name) == key);
    book = exact.firstOrNull ?? candidates.firstOrNull;
    // "amor" alone is a word to search, and so is "es": only a whole name
    // opens a book without a chapter.
    if (book == null || (chapterText == null && exact.isEmpty)) return null;
  } else if (chapterText == null) {
    return null;
  }

  final chapter = int.parse(chapterText ?? '1');
  if (chapter < 1 || chapter > chapterCountOf(book)) return null;
  final verse = int.tryParse(match.group(4) ?? '');
  return StudyPlace(book, chapter, verse == 0 ? null : verse);
}
