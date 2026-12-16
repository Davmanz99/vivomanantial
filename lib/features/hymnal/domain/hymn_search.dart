import '../../../core/utils/text_normalizer.dart';
import 'entities/hymn.dart';

/// One hymn the search turned up, with the line of its lyrics that matched
/// (if the match came from the lyrics rather than the number or title).
class HymnSearchResult {
  const HymnSearchResult({required this.hymn, this.matchedLine});

  final Hymn hymn;

  /// The verse line that holds the phrase, as printed in the hymnal, so the
  /// list can show *why* a hymn came up when its title says nothing of it.
  final String? matchedLine;
}

/// Finds hymns by number, title or any phrase of their lyrics.
///
/// Built for the singer who remembers "algo de un río… de paz" but neither
/// the number nor the title: case, accents (ñ included) and punctuation are
/// ignored, a phrase that runs across a line break still matches, and when
/// the exact phrase is nowhere to be found, hymns holding every word of it,
/// in any order, come up after the exact matches.
class HymnSearch {
  HymnSearch(List<Hymn> hymns) : _entries = [for (final hymn in hymns) _Entry(hymn)];

  final List<_Entry> _entries;

  /// How many hymns the hymnal holds.
  int get length => _entries.length;

  List<HymnSearchResult> search(String rawQuery) {
    final query = normalizeForHymnSearch(rawQuery);
    if (query.isEmpty) {
      return [for (final entry in _entries) HymnSearchResult(hymn: entry.hymn)];
    }

    // A bare number is a hymn number, never a lyric.
    final digits = rawQuery.trim();
    if (int.tryParse(digits) != null) {
      return [
        for (final entry in _entries)
          if (entry.hymn.number.toString().startsWith(digits)) HymnSearchResult(hymn: entry.hymn),
      ];
    }

    final words = query.split(' ');

    // Buckets in the order they are shown: what the singer most likely meant
    // first.
    final byTitle = <HymnSearchResult>[];
    final byLyricPhrase = <HymnSearchResult>[];
    final byAllWords = <HymnSearchResult>[];

    for (final entry in _entries) {
      if (entry.title.contains(query)) {
        byTitle.add(HymnSearchResult(hymn: entry.hymn));
      } else if (entry.lyrics.contains(query)) {
        byLyricPhrase.add(HymnSearchResult(
          hymn: entry.hymn,
          matchedLine: entry.lineFor(words, wholePhrase: query),
        ));
      } else if (words.length > 1 && words.every(entry.hasWord)) {
        byAllWords.add(HymnSearchResult(hymn: entry.hymn, matchedLine: entry.lineFor(words)));
      }
    }

    return [...byTitle, ...byLyricPhrase, ...byAllWords];
  }
}

/// Lower case, accents folded, every run of punctuation or whitespace turned
/// into a single space — so "¡Oh, Señor!" and "oh senor" compare equal.
String normalizeForHymnSearch(String input) {
  return foldForSearch(input)
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
}

class _Entry {
  _Entry(this.hymn)
      : title = ' ${normalizeForHymnSearch(hymn.title)} ',
        lines = [
          for (final verse in hymn.verses)
            for (final line in verse.split('\n'))
              if (_clean(line).isNotEmpty) _clean(line),
        ] {
    normalizedLines = [for (final line in lines) normalizeForHymnSearch(line)];
    // Padded with spaces so whole words can be told from fragments of them.
    lyrics = ' ${normalizedLines.join(' ')} ';
  }

  final Hymn hymn;

  /// Normalized and padded with spaces, like [lyrics].
  final String title;
  final List<String> lines;
  late final List<String> normalizedLines;
  late final String lyrics;

  /// A word counts if it starts a word of the lyrics or title, so "bendic"
  /// still finds "bendícenos" while "or" does not match inside "Señor".
  bool hasWord(String word) => lyrics.contains(' $word') || title.contains(' $word');

  /// The printed line to show for a lyrics match: the one holding the whole
  /// phrase if any single line does, else the one holding the most words.
  String? lineFor(List<String> words, {String? wholePhrase}) {
    if (wholePhrase != null) {
      for (var i = 0; i < lines.length; i++) {
        if (normalizedLines[i].contains(wholePhrase)) return lines[i];
      }
      // The phrase straddles a line break: show where it starts.
      for (var i = 0; i < lines.length - 1; i++) {
        if ('${normalizedLines[i]} ${normalizedLines[i + 1]}'.contains(wholePhrase)) {
          return '${lines[i]} / ${lines[i + 1]}';
        }
      }
    }

    String? best;
    var bestCount = 0;
    for (var i = 0; i < lines.length; i++) {
      final padded = ' ${normalizedLines[i]} ';
      final count = words.where((word) => padded.contains(' $word')).length;
      if (count > bestCount) {
        bestCount = count;
        best = lines[i];
      }
    }
    return best;
  }

  /// Drops the stanza number the hymnal prints at the start of each verse
  /// ("1.- Ven, oh…"), which means nothing out of context.
  static String _clean(String line) =>
      line.trim().replaceFirst(RegExp(r'^\d+\s*\.?\s*-?\s*'), '');
}
