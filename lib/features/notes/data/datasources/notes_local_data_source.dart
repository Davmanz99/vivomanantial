import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/note.dart';

const _notesKey = 'content_notes';

/// Persists the apuntes as a list of JSON strings in [SharedPreferences],
/// mirroring how "Mis guardados" is stored. One note per lesson or class means
/// the list stays in the dozens, so rewriting all of it on every save costs
/// nothing and keeps the storage format trivial.
class NotesLocalDataSource {
  NotesLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  List<Note> readAll() {
    final raw = _prefs.getStringList(_notesKey);
    if (raw == null) return const [];

    final notes = <Note>[];
    for (final entry in raw) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is! Map<String, dynamic>) continue;
        final note = Note.tryFromJson(decoded);
        if (note != null) notes.add(note);
      } on FormatException {
        // Unreadable entry — skip it rather than lose every other note.
        continue;
      }
    }
    return notes;
  }

  Future<void> writeAll(List<Note> notes) {
    return _prefs.setStringList(
      _notesKey,
      notes.map((note) => jsonEncode(note.toJson())).toList(),
    );
  }
}
