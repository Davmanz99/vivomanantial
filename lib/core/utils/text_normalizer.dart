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
  return removeDiacritics(haystack)
      .toLowerCase()
      .contains(removeDiacritics(query).toLowerCase());
}
