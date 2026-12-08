import '../../../core/utils/text_normalizer.dart';
import 'bible_books.dart';

/// What a spoken request asked for. Every part is optional: "del 1 al 8"
/// names no book or chapter (they are the ones on screen), "Salmos 23"
/// names no verses (the whole chapter).
class VoiceCommand {
  const VoiceCommand({this.book, this.chapter, this.fromVerse, this.toVerse});

  final String? book;
  final int? chapter;
  final int? fromVerse;
  final int? toVerse;

  @override
  bool operator ==(Object other) =>
      other is VoiceCommand &&
      other.book == book &&
      other.chapter == chapter &&
      other.fromVerse == fromVerse &&
      other.toVerse == toVerse;

  @override
  int get hashCode => Object.hash(book, chapter, fromVerse, toVerse);

  @override
  String toString() => 'VoiceCommand($book $chapter:$fromVerse-$toVerse)';
}

/// Turns what the speech recogniser heard into a [VoiceCommand], or `null`
/// when nothing in it can be read as a passage.
///
/// Rules rather than a language model: it has to work offline, answer
/// instantly, and do the same thing every time for the same sentence — a
/// listener who can't see the screen has to be able to trust it. It
/// understands, in any order and with any filler around them:
///
/// * a book, spoken the way people say it: "Salmos" or "salmo", "San Juan",
///   "primera de Corintios", "1 Corintios", plus the usual mishearings
///   ("echos" for Hechos);
/// * "capítulo 3";
/// * "versículo 8" / "verso 8";
/// * "del 1 al 8", "desde el 1 hasta el 8", "versículos 1 a 8";
/// * bare numbers after a book — "Juan 3 16", "Juan 3:16";
/// * numbers as digits or as words ("tres", "dieciséis", "ciento diecinueve").
VoiceCommand? parseVoiceCommand(String heard) {
  var text = foldForSearch(heard);

  // "3:16" and "3.16" are a chapter and a verse; "1-8" is a range.
  text = text.replaceAllMapped(
    RegExp(r'(\d+)\s*[:.]\s*(\d+)'),
    (m) => '${m[1]} versiculo ${m[2]}',
  );
  text = text.replaceAllMapped(RegExp(r'(\d+)\s*-\s*(\d+)'), (m) => '${m[1]} al ${m[2]}');
  text = text.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  if (text.isEmpty) return null;

  final tokens = _numbersToDigits(text.split(' '));
  final book = _takeBook(tokens);

  int? chapter;
  int? from;
  int? to;

  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];

    // The number a keyword introduces, past any article or "versículo" in
    // between: "desde el 3", "hasta el versículo 10", "capítulo número 5".
    var at = i + 1;
    while (at < tokens.length && _skippable.contains(tokens[at])) {
      at++;
    }
    final next = at < tokens.length ? int.tryParse(tokens[at]) : null;

    if (_chapterWords.contains(token)) {
      if (next != null) {
        chapter = next;
        i = at;
      }
    } else if (_verseWords.contains(token) || _fromWords.contains(token)) {
      if (next != null) {
        from = next;
        i = at;
      }
    } else if (_toWords.contains(token)) {
      // "a" alone is too common to mean "to" unless a verse is already set.
      if (next != null && (from != null || token != 'a')) {
        to = next;
        i = at;
      }
    } else {
      final bare = int.tryParse(token);
      if (bare == null) continue;
      // Bare numbers fill chapter, then first verse, then last verse —
      // "Juan 3 16", "Salmos 3 1 8", "versículo 16 de Juan 3".
      if (chapter == null) {
        chapter = bare;
      } else if (from == null) {
        from = bare;
      } else {
        to ??= bare;
      }
    }
  }

  if (book == null && chapter == null && from == null) return null;
  if (chapter != null && chapter < 1) chapter = null;
  if (from != null && from < 1) from = null;
  // "del 8 al 1" is a slip of the tongue; the first verse is still useful.
  if (to != null && (from == null || to < from)) to = null;

  return VoiceCommand(book: book, chapter: chapter, fromVerse: from, toVerse: to);
}

const _chapterWords = {'capitulo', 'capitulos', 'cap'};
const _verseWords = {'versiculo', 'versiculos', 'verso', 'versos', 'vers', 'version'};
const _fromWords = {'del', 'desde'};
const _toWords = {'al', 'hasta', 'a'};

/// Words that may sit between a keyword and its number.
const _skippable = {
  'el',
  'la',
  'los',
  'las',
  'numero',
  'versiculo',
  'versiculos',
  'verso',
  'versos',
};

// ---------------------------------------------------------------- books ---

/// Spoken names that aren't simply a book's written name, folded.
const _spokenBooks = {
  'salmo': 'Salmos',
  'san mateo': 'Mateo',
  'san marcos': 'Marcos',
  'san lucas': 'Lucas',
  'san juan': 'Juan',
  'echos': 'Hechos',
  'hechos de los apostoles': 'Hechos',
  'los hechos': 'Hechos',
  'cantar de los cantares': 'Cantares',
  'cantares de salomon': 'Cantares',
  'ruth': 'Rut',
  'revelacion': 'Apocalipsis',
  'apocalipsis de juan': 'Apocalipsis',
  'eclesiastes': 'Eclesiastés',
  'deuteronomio': 'Deuteronomio',
  'job': 'Job',
  'jop': 'Job',
  'nahum': 'Nahúm',
  'filemon': 'Filemón',
  'abdias': 'Abdías',
};

/// Folded name → canonical book, for every book and spoken alias.
final Map<String, String> _bookIndex = {
  for (final book in bibleBooks) foldForSearch(book): book,
  ..._spokenBooks,
};

/// The longest name, in words, so the search knows how far to look ahead.
final int _longestName =
    _bookIndex.keys.map((name) => name.split(' ').length).reduce((a, b) => a > b ? a : b);

/// Spoken ordinals before a numbered book: "primera de Corintios".
const _ordinals = {
  'primera': '1',
  'primero': '1',
  'primer': '1',
  '1ra': '1',
  '1a': '1',
  '1era': '1',
  'segunda': '2',
  'segundo': '2',
  '2da': '2',
  '2a': '2',
  'tercera': '3',
  'tercero': '3',
  '3ra': '3',
  '3a': '3',
};

/// Finds the book in [tokens], removes its words, and returns it.
///
/// Tries the longest phrase first at each position, so "san juan" beats
/// "juan" and "1 juan" beats "juan". A single word only counts when it is a
/// whole name, an alias, or (from four letters) the start of exactly one
/// book — "de", "a" or "el" must never turn into Deuteronomio or Amós.
String? _takeBook(List<String> tokens) {
  for (var i = 0; i < tokens.length; i++) {
    // "primera de corintios", "1 de corintios", "1 corintios".
    // A digit right after "capítulo"/"versículo" is that number, not the
    // "1" of "1 Juan": "capítulo 1 de Juan" is Juan 1.
    final afterKeyword = i > 0 && _isKeyword(tokens[i - 1]);
    final ordinal =
        _ordinals[tokens[i]] ?? (_isSmallOrdinal(tokens[i]) && !afterKeyword ? tokens[i] : null);
    if (ordinal != null) {
      var j = i + 1;
      if (j < tokens.length && tokens[j] == 'de') j++;
      for (var length = _longestName; length >= 1; length--) {
        if (j + length > tokens.length) continue;
        final name = '$ordinal ${tokens.sublist(j, j + length).join(' ')}';
        final book = _bookIndex[name] ?? _uniquePrefix(name);
        if (book != null && RegExp(r'^\d').hasMatch(book)) {
          tokens.removeRange(i, j + length);
          return book;
        }
      }
    }

    for (var length = _longestName; length >= 1; length--) {
      if (i + length > tokens.length) continue;
      final words = tokens.sublist(i, i + length);
      if (words.any((word) => int.tryParse(word) != null)) continue;
      final name = words.join(' ');
      final book = _bookIndex[name] ?? (length == 1 ? _uniquePrefix(name) : null);
      if (book != null) {
        tokens.removeRange(i, i + length);
        return book;
      }
    }
  }
  return null;
}

bool _isSmallOrdinal(String token) => token == '1' || token == '2' || token == '3';

bool _isKeyword(String token) =>
    _chapterWords.contains(token) ||
    _verseWords.contains(token) ||
    _fromWords.contains(token) ||
    _toWords.contains(token);

/// The one book whose folded name starts with [name] ("salm", "corint"),
/// preferring the unnumbered one, or null.
String? _uniquePrefix(String name) {
  final bare = name.replaceFirst(RegExp(r'^\d '), '');
  if (bare.length < 4 || _notBooks.contains(bare)) return null;

  final hits = _bookIndex.entries
      .where((entry) => entry.key.startsWith(name))
      .map((entry) => entry.value)
      .toSet()
      .toList();
  if (hits.length == 1) return hits.first;
  final unnumbered = hits.where((book) => !RegExp(r'^\d').hasMatch(book)).toList();
  return unnumbered.length == 1 ? unnumbered.first : null;
}

/// Words that begin like a book but are part of the request itself.
const _notBooks = {
  'desde',
  'hasta',
  'versiculo',
  'versiculos',
  'verso',
  'versos',
  'capitulo',
  'capitulos',
  'leer',
  'leeme',
  'lee',
  'quiero',
  'escuchar',
  'favor',
  'libro',
  'numero',
  'final',
  'principio',
  'empezar',
  'comenzar',
  'todo',
  'entero',
  'completo',
  'jesus',
  'juanito',
  'mateito',
};

// -------------------------------------------------------------- numbers ---

const _units = {
  'cero': 0,
  'un': 1,
  'uno': 1,
  'una': 1,
  'dos': 2,
  'tres': 3,
  'cuatro': 4,
  'cinco': 5,
  'seis': 6,
  'siete': 7,
  'ocho': 8,
  'nueve': 9,
};

const _teens = {
  'diez': 10,
  'once': 11,
  'doce': 12,
  'trece': 13,
  'catorce': 14,
  'quince': 15,
  'dieciseis': 16,
  'diecisiete': 17,
  'dieciocho': 18,
  'diecinueve': 19,
  'veinte': 20,
  'veintiun': 21,
  'veintiuno': 21,
  'veintiuna': 21,
  'veintidos': 22,
  'veintitres': 23,
  'veinticuatro': 24,
  'veinticinco': 25,
  'veintiseis': 26,
  'veintisiete': 27,
  'veintiocho': 28,
  'veintinueve': 29,
};

const _tens = {
  'treinta': 30,
  'cuarenta': 40,
  'cincuenta': 50,
  'sesenta': 60,
  'setenta': 70,
  'ochenta': 80,
  'noventa': 90,
};

const _hundreds = {'cien': 100, 'ciento': 100};

/// Replaces runs of number words with digits: "ciento diecinueve" → "119",
/// "treinta y uno" → "31". Other tokens pass through untouched.
List<String> _numbersToDigits(List<String> tokens) {
  final out = <String>[];
  var i = 0;

  while (i < tokens.length) {
    var value = 0;
    var consumed = 0;

    final hundred = _hundreds[tokens[i]];
    if (hundred != null) {
      value = hundred;
      consumed = 1;
    }

    final at = i + consumed;
    if (at < tokens.length) {
      final word = tokens[at];
      final unit = _units[word];
      final teen = _teens[word];
      final ten = _tens[word];
      if (teen != null) {
        value += teen;
        consumed++;
      } else if (ten != null) {
        value += ten;
        consumed++;
        // "treinta y uno": the "y" only joins a ten to a unit.
        if (at + 2 < tokens.length && tokens[at + 1] == 'y' && _units[tokens[at + 2]] != null) {
          value += _units[tokens[at + 2]]!;
          consumed += 2;
        }
      } else if (unit != null && (consumed > 0 || _standsAlone(tokens, at))) {
        value += unit;
        consumed++;
      }
    }

    if (consumed == 0) {
      out.add(tokens[i]);
      i++;
    } else {
      out.add('$value');
      i += consumed;
    }
  }
  return out;
}

/// "un"/"una" are articles as often as numbers; they only count as one when
/// a keyword or another number is right next to them.
bool _standsAlone(List<String> tokens, int index) {
  final word = tokens[index];
  if (word != 'un' && word != 'una') return true;
  return index > 0 && _isKeyword(tokens[index - 1]);
}
