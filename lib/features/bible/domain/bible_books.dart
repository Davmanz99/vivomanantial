/// The 66 canonical Bible books, in reading order. This is a fixed taxonomy
/// (not editorial content), so it stays as a plain code constant rather than
/// a JSON asset.
const List<String> bibleBooks = [
  'Génesis',
  'Éxodo',
  'Levítico',
  'Números',
  'Deuteronomio',
  'Josué',
  'Jueces',
  'Rut',
  '1 Samuel',
  '2 Samuel',
  '1 Reyes',
  '2 Reyes',
  '1 Crónicas',
  '2 Crónicas',
  'Esdras',
  'Nehemías',
  'Ester',
  'Job',
  'Salmos',
  'Proverbios',
  'Eclesiastés',
  'Cantares',
  'Isaías',
  'Jeremías',
  'Lamentaciones',
  'Ezequiel',
  'Daniel',
  'Oseas',
  'Joel',
  'Amós',
  'Abdías',
  'Jonás',
  'Miqueas',
  'Nahúm',
  'Habacuc',
  'Sofonías',
  'Hageo',
  'Zacarías',
  'Malaquías',
  'Mateo',
  'Marcos',
  'Lucas',
  'Juan',
  'Hechos',
  'Romanos',
  '1 Corintios',
  '2 Corintios',
  'Gálatas',
  'Efesios',
  'Filipenses',
  'Colosenses',
  '1 Tesalonicenses',
  '2 Tesalonicenses',
  '1 Timoteo',
  '2 Timoteo',
  'Tito',
  'Filemón',
  'Hebreos',
  'Santiago',
  '1 Pedro',
  '2 Pedro',
  '1 Juan',
  '2 Juan',
  '3 Juan',
  'Judas',
  'Apocalipsis',
];

/// How many chapters each book has.
///
/// Verified against the bundled `assets/libros/*.txt` files rather than
/// copied from a reference, so the chapter grid can never offer a chapter
/// the app has no text for. A test keeps the two in step.
const Map<String, int> bibleChapterCounts = {
  'Génesis': 50,
  'Éxodo': 40,
  'Levítico': 27,
  'Números': 36,
  'Deuteronomio': 34,
  'Josué': 24,
  'Jueces': 21,
  'Rut': 4,
  '1 Samuel': 31,
  '2 Samuel': 24,
  '1 Reyes': 22,
  '2 Reyes': 25,
  '1 Crónicas': 29,
  '2 Crónicas': 36,
  'Esdras': 10,
  'Nehemías': 13,
  'Ester': 10,
  'Job': 42,
  'Salmos': 150,
  'Proverbios': 31,
  'Eclesiastés': 12,
  'Cantares': 8,
  'Isaías': 66,
  'Jeremías': 52,
  'Lamentaciones': 5,
  'Ezequiel': 48,
  'Daniel': 12,
  'Oseas': 14,
  'Joel': 3,
  'Amós': 9,
  'Abdías': 1,
  'Jonás': 4,
  'Miqueas': 7,
  'Nahúm': 3,
  'Habacuc': 3,
  'Sofonías': 3,
  'Hageo': 2,
  'Zacarías': 14,
  'Malaquías': 4,
  'Mateo': 28,
  'Marcos': 16,
  'Lucas': 24,
  'Juan': 21,
  'Hechos': 28,
  'Romanos': 16,
  '1 Corintios': 16,
  '2 Corintios': 13,
  'Gálatas': 6,
  'Efesios': 6,
  'Filipenses': 4,
  'Colosenses': 4,
  '1 Tesalonicenses': 5,
  '2 Tesalonicenses': 3,
  '1 Timoteo': 6,
  '2 Timoteo': 4,
  'Tito': 3,
  'Filemón': 1,
  'Hebreos': 13,
  'Santiago': 5,
  '1 Pedro': 5,
  '2 Pedro': 3,
  '1 Juan': 5,
  '2 Juan': 1,
  '3 Juan': 1,
  'Judas': 1,
  'Apocalipsis': 22,
};

/// Chapters in the whole Bible — the denominator of the reading progress.
final int totalBibleChapters = bibleChapterCounts.values.fold(0, (sum, count) => sum + count);

int chapterCountOf(String book) => bibleChapterCounts[book] ?? 0;

/// Where the New Testament starts inside [bibleBooks] — Malaquías is the
/// 39th and last book of the Old Testament.
const _newTestamentStart = 39;

/// The two halves readers actually navigate by. Derived from [bibleBooks]
/// rather than duplicated, so the canonical order stays the single source of
/// truth and the two lists can never drift apart.
final List<String> oldTestamentBooks = List.unmodifiable(bibleBooks.sublist(0, _newTestamentStart));

final List<String> newTestamentBooks = List.unmodifiable(bibleBooks.sublist(_newTestamentStart));

/// The testament a book belongs to, used to label it when search results mix
/// both halves together.
enum Testament {
  old('Antiguo Testamento', 'Antiguo'),
  brandNew('Nuevo Testamento', 'Nuevo');

  const Testament(this.label, this.shortLabel);

  final String label;
  final String shortLabel;
}

Testament testamentOf(String book) {
  return oldTestamentBooks.contains(book) ? Testament.old : Testament.brandNew;
}
