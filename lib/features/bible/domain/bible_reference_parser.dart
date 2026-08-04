import 'bible_books.dart';

/// A pointer into the text, e.g. "Romanos 12" or "Romanos 12:2" — enough to
/// jump the reader to the right place.
class BibleReference {
  const BibleReference({required this.book, required this.chapter, this.verse});

  final String book;
  final int chapter;

  /// The first verse of the citation, when it named one. `null` for a
  /// chapter-only reference like "Romanos 12", which opens at the top.
  /// A range ("Romanos 12:1-5") keeps its first verse: that is where the
  /// reader needs to land, and the rest follows on screen.
  final int? verse;
}

/// Where [reference] was found inside the original text, so callers can
/// render the surrounding prose as plain text and only the citation itself
/// as a link.
class BibleReferenceMatch {
  const BibleReferenceMatch({required this.start, required this.end, required this.reference});

  final int start;
  final int end;
  final BibleReference reference;
}

// Singular/plural or spelling variants that appear in the app's own lesson
// and expositor content but aren't the canonical name used by [bibleBooks].
const _bookAliases = {'Salmo': 'Salmos'};

// Matches an optional "S. " (San) prefix used for the Gospels, an optional
// leading book number in any of the styles used in the source content
// ("1 ", "1a ", "1° "), the book name itself, and a chapter with an
// optional ":verse" or ":verse-verse" suffix.
final _referencePattern = RegExp(
  r'(?:S\.\s*)?(?:([123])\s*[°a]?\.?\s*)?'
  r'([A-ZÁÉÍÓÚÑ][a-záéíóúñÁÉÍÓÚÑ]+)\s+(\d{1,3})(?::(\d{1,3})(?:-\d{1,3})?)?',
);

/// A single verse pointer parsed from a complete citation like "Salmos 23:1".
///
/// Separate from [findBibleReferences], which scans prose and only needs to
/// reach a chapter: identifying a *saved* verse requires the verse number
/// too, and the citation it parses is the whole string rather than a match
/// inside one.
({String book, int chapter, int verse})? parseVerseCitation(String citation) {
  final matches = findBibleReferences(citation);
  if (matches.isEmpty) return null;

  final reference = matches.first.reference;
  final verse = reference.verse;
  if (verse == null) return null;

  return (book: reference.book, chapter: reference.chapter, verse: verse);
}

/// Scans [text] for Bible references it can resolve to one of [bibleBooks],
/// in the order they appear. Unrecognized book names (typos, abbreviations
/// not covered by [_bookAliases]) are silently skipped rather than guessed.
List<BibleReferenceMatch> findBibleReferences(String text) {
  final matches = <BibleReferenceMatch>[];

  for (final match in _referencePattern.allMatches(text)) {
    final numberPrefix = match.group(1);
    final word = match.group(2)!;
    final candidate = numberPrefix != null ? '$numberPrefix $word' : (_bookAliases[word] ?? word);

    if (!bibleBooks.contains(candidate)) continue;

    final chapter = int.tryParse(match.group(3)!);
    if (chapter == null) continue;

    matches.add(BibleReferenceMatch(
      start: match.start,
      end: match.end,
      reference: BibleReference(
        book: candidate,
        chapter: chapter,
        verse: int.tryParse(match.group(4) ?? ''),
      ),
    ));
  }

  return matches;
}
