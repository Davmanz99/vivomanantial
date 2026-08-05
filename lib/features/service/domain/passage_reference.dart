import '../../bible/domain/bible_books.dart';

/// A passage someone typed to be looked up: a book, a chapter, and either
/// nothing (the whole chapter), one verse, or a range.
class PassageReference {
  const PassageReference({
    required this.book,
    required this.chapter,
    this.firstVerse,
    this.lastVerse,
  });

  final String book;
  final int chapter;

  /// `null` for a chapter-wide reference like "Salmos 23".
  final int? firstVerse;

  /// Equal to [firstVerse] for a single verse; larger for a range.
  final int? lastVerse;

  /// The canonical way to write this reference — what gets shown over the
  /// text in the pulpit, and what makes two spellings of the same passage
  /// ("jn 3:16", "Juan 3.16") land on one label.
  String get label {
    if (firstVerse == null) return '$book $chapter';
    if (lastVerse == null || lastVerse == firstVerse) return '$book $chapter:$firstVerse';
    return '$book $chapter:$firstVerse-$lastVerse';
  }

  bool includes(int verse) {
    if (firstVerse == null) return true;
    return verse >= firstVerse! && verse <= (lastVerse ?? firstVerse!);
  }
}

// Accepts an optional book number in any style people actually type
// ("1 Juan", "1a Juan", "1° Juan", "1juan"), the book name, the chapter, and
// an optional verse or verse range separated by ':' or '.'.
final _passagePattern = RegExp(
  // The ordinal marker is nested inside the number group on purpose: left
  // optional on its own it would eat the leading "a" of "Amós".
  r'^\s*(?:([123])\s*[°ªa]?\.?\s*)?'
  r'([a-záéíóúüñ][a-záéíóúüñ\s]*?)\s*'
  r'(\d{1,3})'
  r'(?:\s*[:.,]\s*(\d{1,3})(?:\s*[-–a]\s*(\d{1,3}))?)?\s*$',
  caseSensitive: false,
);

/// Strips accents and case so "Génesis", "genesis" and "GENESIS" all compare
/// equal. Someone typing a reference on a phone will not reach for the
/// accents, and a reference that fails to resolve over a missing tilde is
/// exactly the time-waster this is meant to remove.
String _fold(String value) {
  const accented = 'áéíóúüñÁÉÍÓÚÜÑ';
  const plain = 'aeiouunAEIOUUN';

  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    final index = accented.indexOf(char);
    buffer.write(index < 0 ? char : plain[index]);
  }
  return buffer.toString().toLowerCase().trim();
}

// The abbreviations printed in Spanish Bibles that are contractions rather
// than prefixes, so no amount of prefix matching would reach them: "Jn" is
// not the start of "Juan". Only these need listing — "gal", "1 cor" and
// "salmo" already resolve by prefix.
const _abbreviations = {
  'gn': 'Génesis', 'ex': 'Éxodo', 'lv': 'Levítico', 'nm': 'Números',
  'dt': 'Deuteronomio', 'jos': 'Josué', 'jue': 'Jueces',
  '1 s': '1 Samuel', '2 s': '2 Samuel', '1 r': '1 Reyes', '2 r': '2 Reyes',
  '1 cr': '1 Crónicas', '2 cr': '2 Crónicas', 'neh': 'Nehemías',
  'sal': 'Salmos', 'pr': 'Proverbios', 'ec': 'Eclesiastés', 'cnt': 'Cantares',
  'is': 'Isaías', 'jer': 'Jeremías', 'lm': 'Lamentaciones', 'ez': 'Ezequiel',
  'dn': 'Daniel', 'os': 'Oseas', 'am': 'Amós', 'jon': 'Jonás', 'miq': 'Miqueas',
  'hab': 'Habacuc', 'zac': 'Zacarías', 'mal': 'Malaquías',
  'mt': 'Mateo', 'mc': 'Marcos', 'mr': 'Marcos', 'lc': 'Lucas', 'jn': 'Juan',
  'hch': 'Hechos', 'ro': 'Romanos', 'rom': 'Romanos',
  '1 co': '1 Corintios', '2 co': '2 Corintios', 'ga': 'Gálatas',
  'ef': 'Efesios', 'flp': 'Filipenses', 'flm': 'Filemón', 'col': 'Colosenses',
  '1 ts': '1 Tesalonicenses', '2 ts': '2 Tesalonicenses',
  '1 ti': '1 Timoteo', '2 ti': '2 Timoteo', 'tit': 'Tito',
  'he': 'Hebreos', 'heb': 'Hebreos', 'stg': 'Santiago',
  '1 p': '1 Pedro', '2 p': '2 Pedro',
  '1 jn': '1 Juan', '2 jn': '2 Juan', '3 jn': '3 Juan',
  'jud': 'Judas', 'ap': 'Apocalipsis',
  // Singulars, because that is how the books get said out loud.
  'salmo': 'Salmos', 'cantar': 'Cantares', 'proverbio': 'Proverbios',
  'hebreo': 'Hebreos', 'romano': 'Romanos',
  // Longer short forms. The list only grows: inside an outline nothing but
  // this table and the full names may match, so every spelling somebody
  // actually writes has to be in it, and adding one can never cause a false
  // positive the way loosening the rule would.
  'gen': 'Génesis', 'exo': 'Éxodo', 'lev': 'Levítico', 'num': 'Números',
  'deut': 'Deuteronomio', 'deu': 'Deuteronomio',
  'ecl': 'Eclesiastés', 'isa': 'Isaías', 'lam': 'Lamentaciones',
  'eze': 'Ezequiel', 'dan': 'Daniel', 'ose': 'Oseas', 'amo': 'Amós',
  'abd': 'Abdías', 'nah': 'Nahúm', 'sof': 'Sofonías', 'hag': 'Hageo',
  'mat': 'Mateo', 'mar': 'Marcos', 'luc': 'Lucas', 'jua': 'Juan',
  'gal': 'Gálatas', 'efe': 'Efesios', 'apoc': 'Apocalipsis',
  // No bare 'fil': Filipenses and Filemón both claim it, and this table is
  // not allowed to guess any more than the prefix rule is.
  '1 cor': '1 Corintios', '2 cor': '2 Corintios',
  '1 tes': '1 Tesalonicenses', '2 tes': '2 Tesalonicenses',
  '1 tim': '1 Timoteo', '2 tim': '2 Timoteo',
  '1 ped': '1 Pedro', '2 ped': '2 Pedro',
  '1 sam': '1 Samuel', '2 sam': '2 Samuel',
  '1 rey': '1 Reyes', '2 rey': '2 Reyes',
  '1 juan': '1 Juan', '2 juan': '2 Juan', '3 juan': '3 Juan',
};

// A label always ends in its numbers, and the book is whatever precedes
// them — which is why "1 Corintios 13:4-7" splits at the second space and
// not the first.
final _labelPattern = RegExp(r'^(.+?)\s+([\d:\-]+)$');

/// Splits a reference label into the two parts that get set differently:
/// the book, and the chapter and verses.
///
/// Printed as bold book plus italic numbers, a quoted passage announces
/// itself at a glance instead of having to be read to be identified. Whoever
/// is following in their own Bible only needs those two pieces, in that
/// order.
///
/// A label that does not end in numbers comes back whole as the book, so
/// nothing is ever lost to a pattern that failed to match.
({String book, String numbers}) splitReferenceLabel(String label) {
  final match = _labelPattern.firstMatch(label.trim());
  if (match == null) return (book: label.trim(), numbers: '');

  return (book: match.group(1)!, numbers: match.group(2)!);
}

// Same shape as [_passagePattern] but unanchored, for finding citations
// inside a sentence rather than reading a field that contains only one.
final _prosePattern = RegExp(
  r'(?:\b([123])\s*[°ªa]?\.?\s*)?'
  r'\b([a-záéíóúüñ]{2,})\s*'
  r'(\d{1,3})'
  r'(?:\s*[:.]\s*(\d{1,3})(?:\s*-\s*(\d{1,3}))?)?',
  caseSensitive: false,
);

/// Where a citation sits inside a longer text, so a printed outline can put
/// the verse right after the line that mentions it.
class PassageMatch {
  const PassageMatch({required this.start, required this.end, required this.reference});

  final int start;
  final int end;
  final PassageReference reference;
}

/// Finds the citations inside a sermon outline, in the order they appear.
///
/// Deliberately stricter than [parsePassageReference]: here only full book
/// names and the known abbreviations count, never an arbitrary prefix.
/// Prose is full of words that happen to begin like a book and are followed
/// by a number — "hablamos de 3 cosas" would otherwise file itself under
/// Deuteronomio 3, and a wrong verse printed in a sermon is worse than a
/// missing one.
List<PassageMatch> findPassageReferences(String text) {
  final matches = <PassageMatch>[];

  for (final match in _prosePattern.allMatches(text)) {
    final numberPrefix = match.group(1);
    final name = match.group(2)!;
    final typed = numberPrefix == null ? name : '$numberPrefix $name';

    final book = _resolveStrictly(typed);
    if (book == null) continue;

    final chapter = int.tryParse(match.group(3)!);
    if (chapter == null || chapter < 1) continue;

    final first = int.tryParse(match.group(4) ?? '');
    final last = int.tryParse(match.group(5) ?? '');

    matches.add(PassageMatch(
      start: match.start,
      end: match.end,
      reference: PassageReference(
        book: book,
        chapter: chapter,
        firstVerse: first,
        lastVerse: last != null && first != null && last >= first ? last : first,
      ),
    ));
  }

  return matches;
}

/// The closed half of [resolveBookName]: an exact name or a listed
/// abbreviation, nothing inferred.
String? _resolveStrictly(String typed) {
  final needle = _fold(typed);
  if (needle.isEmpty) return null;

  for (final book in bibleBooks) {
    if (_fold(book) == needle) return book;
  }

  // Checked against the canon rather than trusted: an abbreviation mapped to
  // a name no book actually has ("Samuel", which is only ever 1 or 2) would
  // otherwise resolve to a lookup that quietly returns nothing.
  final abbreviated = _abbreviations[needle];
  return bibleBooks.contains(abbreviated) ? abbreviated : null;
}

/// Resolves a typed book name to its canonical spelling, accepting the usual
/// abbreviations and any unambiguous prefix, so "jn", "gal" and "1 cor" work.
///
/// Returns `null` when nothing matches *or* when the prefix fits more than
/// one book ("j" could be Job, Joel, Jonás, Juan…). Guessing between them
/// would silently file a sermon under the wrong passage, which is worse than
/// asking for two more letters.
String? resolveBookName(String typed) {
  final needle = _fold(typed);
  if (needle.isEmpty) return null;

  final exact = bibleBooks.where((book) => _fold(book) == needle);
  if (exact.isNotEmpty) return exact.first;

  // Consulted before prefixes: a contraction is not a prefix, and the two
  // rules must not race.
  final abbreviated = _abbreviations[needle];
  if (abbreviated != null) return abbreviated;

  // "salmo" for "Salmos", "cantar" for "Cantares" — the singular is what
  // most people say out loud.
  final prefixed = bibleBooks.where((book) => _fold(book).startsWith(needle)).toList();
  if (prefixed.length == 1) return prefixed.first;

  // A numbered book typed without its number ("juan" when the text says
  // "Juan") must not be swallowed by "1 Juan"; the unnumbered book wins.
  final unnumbered = prefixed.where((book) => !RegExp(r'^\d').hasMatch(book)).toList();
  if (unnumbered.length == 1) return unnumbered.first;

  return null;
}

/// Parses a whole typed reference — "Juan 3:16", "jn 3.16-18", "salmo 23",
/// "1 co 13:4 a 7" — into something the app can look up.
///
/// Returns `null` for anything it cannot resolve with confidence, so the
/// editor can say "no encuentro esa cita" instead of storing a wrong one.
PassageReference? parsePassageReference(String input) {
  final match = _passagePattern.firstMatch(input.trim());
  if (match == null) return null;

  final numberPrefix = match.group(1);
  final name = match.group(2);
  if (name == null || name.trim().isEmpty) return null;

  final typedBook = numberPrefix == null ? name : '$numberPrefix ${name.trim()}';
  final book = resolveBookName(typedBook);
  if (book == null) return null;

  final chapter = int.tryParse(match.group(3)!);
  if (chapter == null || chapter < 1) return null;

  final first = int.tryParse(match.group(4) ?? '');
  final last = int.tryParse(match.group(5) ?? '');

  return PassageReference(
    book: book,
    chapter: chapter,
    firstVerse: first,
    // A backwards range ("16-14") is a typo; keeping only the first verse
    // still gives the right starting point.
    lastVerse: last != null && first != null && last >= first ? last : first,
  );
}
