import 'dart:typed_data';

const _accented = 'áéíóúÁÉÍÓÚ';
const _plain = 'aeiouAEIOU';

/// Strips Spanish accents from [input].
String removeDiacritics(String input) {
  var result = input;
  for (var i = 0; i < _accented.length; i++) {
    result = result.replaceAll(_accented[i], _plain[i]);
  }
  return result;
}

/// Converts a book title (e.g. "Génesis") into the slug used by the bundled
/// asset file names (e.g. "genesis").
String slugify(String input) {
  return removeDiacritics(input).toLowerCase().replaceAll(' ', '_');
}

/// Case- and accent-insensitive substring check, so searching "jose" also
/// finds "José" and "JOSÉ".
bool matchesQuery(String haystack, String query) {
  if (query.isEmpty) return true;
  return removeDiacritics(haystack).toLowerCase().contains(removeDiacritics(query).toLowerCase());
}

/// The letters the search treats as the same letter. Wider than
/// [removeDiacritics] — which only exists to build asset file names — because
/// someone hunting for a half-remembered verse types "senor" and "corazon",
/// and the text says "Señor" and "corazón".
const _searchFolds = {
  'á': 'a',
  'à': 'a',
  'ä': 'a',
  'â': 'a',
  'é': 'e',
  'è': 'e',
  'ë': 'e',
  'ê': 'e',
  'í': 'i',
  'ì': 'i',
  'ï': 'i',
  'î': 'i',
  'ó': 'o',
  'ò': 'o',
  'ö': 'o',
  'ô': 'o',
  'ú': 'u',
  'ù': 'u',
  'ü': 'u',
  'û': 'u',
  'ñ': 'n',
  'ç': 'c',
};

/// [_searchFolds] as code units, upper case included, resolved once.
final Map<int, int> _foldTable = {
  for (final entry in _searchFolds.entries) ...{
    entry.key.codeUnitAt(0): entry.value.codeUnitAt(0),
    entry.key.toUpperCase().codeUnitAt(0): entry.value.codeUnitAt(0),
  },
};

/// Folds [input] into the form the Bible text search compares against: lower
/// case, and with every accented letter reduced to its bare one.
///
/// Deliberately length-preserving — one code unit in, one code unit out — so
/// a position found in the folded text points at the very same character of
/// the original. That is what lets the results underline the words that
/// actually matched instead of guessing where they fell.
String foldForSearch(String input) {
  final units = Uint16List.fromList(input.codeUnits);

  for (var i = 0; i < units.length; i++) {
    final unit = units[i];
    if (unit >= _upperA && unit <= _upperZ) {
      units[i] = unit + _caseOffset;
    } else if (unit >= 0x80) {
      final folded = _foldTable[unit];
      if (folded != null) units[i] = folded;
    }
  }

  return String.fromCharCodes(units);
}

const _upperA = 0x41;
const _upperZ = 0x5A;
const _caseOffset = 0x20;
