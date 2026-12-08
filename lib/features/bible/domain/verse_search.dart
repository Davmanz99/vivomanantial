import '../../../core/utils/text_normalizer.dart';
import 'bible_books.dart';
import 'entities/bible_verse.dart';

/// Which half of the Bible a search looks at.
enum SearchScope {
  all('Toda la Biblia'),
  oldTestament('Antiguo'),
  newTestament('Nuevo');

  const SearchScope(this.label);

  final String label;

  bool includes(Testament testament) {
    return switch (this) {
      SearchScope.all => true,
      SearchScope.oldTestament => testament == Testament.old,
      SearchScope.newTestament => testament == Testament.brandNew,
    };
  }
}

/// The order results come back in.
///
/// Two orders because the screen answers two questions. "I don't remember the
/// verse" wants the closest match first; "where else does it say this?" wants
/// to walk the Bible from Génesis to Apocalipsis.
enum SearchSort {
  relevance('Relevancia'),
  canonical('Orden bíblico');

  const SearchSort(this.label);

  final String label;

  SearchSort get other => this == relevance ? canonical : relevance;
}

/// One verse held in the form the search compares against.
class IndexedVerse {
  const IndexedVerse({
    required this.verse,
    required this.folded,
    required this.position,
    required this.testament,
  });

  final BibleVerse verse;

  /// [BibleVerse.text] run through [foldForSearch], computed once when the
  /// index is built rather than on every keystroke: folding 4,5 MB of text
  /// per query is the difference between results that appear as you type and
  /// a screen that stutters.
  final String folded;

  /// Where this verse falls in the whole Bible, from 0 at Génesis 1:1. It is
  /// the canonical order, and also the tie-break between equally good matches.
  final int position;

  final Testament testament;
}

/// What the reader typed, broken into the pieces a verse has to contain.
class VerseQuery {
  const VerseQuery._(this.terms, this.phrase);

  /// Every term must appear in a verse for it to match — words in any order,
  /// which is the whole point when the memory is "algo de tal manera amó
  /// Dios al mundo" and the wording is off.
  final List<String> terms;

  /// The terms joined back together, used only to reward a verse that has
  /// them contiguous and in the order they were typed.
  final String phrase;

  bool get isEmpty => terms.isEmpty;

  /// Parses [raw] into folded terms. Words inside double quotes stay together
  /// as one term, so `"en el principio"` asks for that exact phrase while the
  /// same words unquoted match a verse that merely holds all three.
  factory VerseQuery.parse(String raw) {
    final folded = foldForSearch(raw);
    final terms = <String>[];

    for (final match in _quotedPattern.allMatches(folded)) {
      final phrase = match.group(1)!.trim().replaceAll(_whitespacePattern, ' ');
      if (phrase.isNotEmpty) terms.add(phrase);
    }

    for (final word in folded.replaceAll(_quotedPattern, ' ').split(_whitespacePattern)) {
      // Trimmed of the punctuation people type around words ("¿Dónde",
      // "mundo,"), which the verse text has too but never in the same place.
      final term = word.replaceAll(_edgePunctuationPattern, '');
      if (term.isNotEmpty) terms.add(term);
    }

    return VerseQuery._(List.unmodifiable(terms), terms.join(' '));
  }
}

final _quotedPattern = RegExp('"([^"]*)"');
final _whitespacePattern = RegExp(r'\s+');

// Folding leaves every Spanish letter in ASCII, so this only strips what is
// genuinely punctuation.
final _edgePunctuationPattern = RegExp(r'^[^a-z0-9]+|[^a-z0-9]+$');

/// A verse that matched, with everything the list needs to draw it.
class VerseMatch {
  const VerseMatch({
    required this.verse,
    required this.highlights,
    required this.score,
    required this.position,
  });

  final BibleVerse verse;

  /// Where the query's words fall inside [BibleVerse.text], as `[start, end)`
  /// ranges, already merged and in reading order.
  final List<(int start, int end)> highlights;

  final int score;
  final int position;
}

/// A page of results, plus how many there were before the cap.
class VerseSearchResults {
  const VerseSearchResults({required this.matches, required this.total});

  const VerseSearchResults.empty()
      : matches = const [],
        total = 0;

  final List<VerseMatch> matches;

  /// Every verse that matched, even the ones past the limit — "1.204
  /// versículos" tells the reader to add a word far better than a list that
  /// simply stops.
  final int total;

  bool get isEmpty => matches.isEmpty;
  bool get isCapped => total > matches.length;
}

/// A term found on its own word boundaries is worth more than one found
/// inside a longer word: searching "amor" should put "el amor de Dios" above
/// "los amores del mundo".
const _wholeWordScore = 3;
const _partialScore = 1;

/// Paid once when every word appears contiguously, in the order typed.
const _phraseBonus = 5;

/// The whole Bible, folded and ready to be searched.
class VerseSearchIndex {
  const VerseSearchIndex(this.entries);

  final List<IndexedVerse> entries;

  int get verseCount => entries.length;

  VerseSearchResults search(
    VerseQuery query, {
    SearchScope scope = SearchScope.all,
    SearchSort sort = SearchSort.relevance,
    int limit = 200,
  }) {
    if (query.isEmpty) return const VerseSearchResults.empty();

    final matches = <VerseMatch>[];
    for (final entry in entries) {
      if (!scope.includes(entry.testament)) continue;

      final match = _match(entry, query);
      if (match != null) matches.add(match);
    }

    // Sorted explicitly on both keys because `List.sort` is not stable: the
    // canonical order has to be spelled out or equally good matches come back
    // shuffled from one query to the next.
    matches.sort((a, b) {
      if (sort == SearchSort.relevance && a.score != b.score) return b.score - a.score;
      return a.position - b.position;
    });

    return VerseSearchResults(
      matches: matches.length <= limit ? matches : matches.sublist(0, limit),
      total: matches.length,
    );
  }
}

VerseMatch? _match(IndexedVerse entry, VerseQuery query) {
  final folded = entry.folded;
  final highlights = <(int, int)>[];
  var score = 0;

  for (final term in query.terms) {
    var termScore = 0;

    for (var from = 0;;) {
      final start = folded.indexOf(term, from);
      if (start < 0) break;

      final end = start + term.length;
      highlights.add((start, end));

      final isWholeWord = !_isWordCharAt(folded, start - 1) && !_isWordCharAt(folded, end);
      if (isWholeWord) {
        termScore = _wholeWordScore;
      } else if (termScore == 0) {
        termScore = _partialScore;
      }

      from = end;
    }

    // A verse missing any one of the words is not the verse being looked for.
    if (termScore == 0) return null;
    score += termScore;
  }

  if (query.terms.length > 1 && folded.contains(query.phrase)) {
    score += _phraseBonus;
  }

  return VerseMatch(
    verse: entry.verse,
    highlights: _mergeRanges(highlights),
    score: score,
    position: entry.position,
  );
}

/// Anything outside the space-and-punctuation the text is written with counts
/// as part of a word, so an unfolded character can never split one by accident.
bool _isWordCharAt(String text, int index) {
  if (index < 0 || index >= text.length) return false;

  final unit = text.codeUnitAt(index);
  const zero = 0x30, nine = 0x39, lowerA = 0x61, lowerZ = 0x7A;

  return (unit >= lowerA && unit <= lowerZ) || (unit >= zero && unit <= nine) || unit >= 0x80;
}

/// Overlapping or touching hits become one range, so two words next to each
/// other are underlined as the phrase they are rather than as two fragments.
List<(int, int)> _mergeRanges(List<(int, int)> ranges) {
  if (ranges.length < 2) return ranges;

  ranges.sort((a, b) => a.$1 - b.$1);

  final merged = <(int, int)>[ranges.first];
  for (final range in ranges.skip(1)) {
    final last = merged.last;
    if (range.$1 <= last.$2) {
      merged[merged.length - 1] = (last.$1, range.$2 > last.$2 ? range.$2 : last.$2);
    } else {
      merged.add(range);
    }
  }

  return merged;
}

/// Builds the searchable form of one book's verses, continuing the running
/// [firstPosition] so a verse's position keeps meaning "where it falls in the
/// whole Bible" once the books are concatenated.
List<IndexedVerse> indexBookVerses(List<BibleVerse> verses, {required int firstPosition}) {
  final testament = verses.isEmpty ? Testament.old : testamentOf(verses.first.book);

  return [
    for (var i = 0; i < verses.length; i++)
      IndexedVerse(
        verse: verses[i],
        folded: foldForSearch(verses[i].text),
        position: firstPosition + i,
        testament: testament,
      ),
  ];
}
