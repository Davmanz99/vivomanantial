import 'dart:convert';

import 'package:archive/archive.dart';

import 'verse_note.dart';

/// Packs notes on verses into the text of a link, and back.
///
/// The notes travel in the link itself, like a service someone sends: it
/// needs no account and no server. The verses' own text is left out, since
/// the app on the other side has it.
abstract final class NoteLinkCodec {
  /// Changes if the format ever does, so an old app says it cannot read the
  /// link instead of misreading it.
  static const _version = '1';

  /// Closes every link. Base64 can end in `-` or `_`, which chat apps leave
  /// out when they turn a text into a link; a letter is always included.
  static const _end = 'z';

  /// What a chat message can comfortably carry. Anything longer goes as text.
  static const _maxLength = 16 * 1024;

  /// `null` when the notes are too long for a link.
  static String? encode(List<VerseNote> notes) {
    final json = jsonEncode([
      for (final note in notes) [note.at.book, note.at.chapter, note.at.verse, note.text],
    ]);
    final bytes = const ZLibEncoder().encode(utf8.encode(json));
    final data = '$_version${base64Url.encode(bytes).replaceAll('=', '')}$_end';
    return data.length > _maxLength ? null : data;
  }

  /// The notes in [data], or `null` when the link is damaged, cut short or
  /// made by something else.
  static List<VerseNote>? decode(String data) {
    if (data.length < 3 || data.length > _maxLength) return null;
    if (!data.startsWith(_version) || !data.endsWith(_end)) return null;
    try {
      final body = base64Url.normalize(data.substring(1, data.length - 1));
      final bytes = const ZLibDecoder().decodeBytes(base64Url.decode(body));
      final notes = <String, VerseNote>{};
      for (final entry in (jsonDecode(utf8.decode(bytes)) as List).cast<List<dynamic>>()) {
        final key = verseNoteKey((
          book: entry[0] as String,
          chapter: entry[1] as int,
          verse: entry[2] as int,
        ));
        // Through the key, which only accepts verses that can exist.
        final at = verseOfNoteKey(key);
        final text = (entry[3] as String).trim();
        if (at != null && text.isNotEmpty) notes[key] = VerseNote(at, text);
      }
      return notes.isEmpty ? null : (notes.values.toList()..sort(VerseNote.compare));
    } catch (_) {
      return null;
    }
  }
}
