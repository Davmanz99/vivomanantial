import 'package:shared_preferences/shared_preferences.dart';

const _readChaptersKey = 'bible_read_chapters';

/// Persists which chapters the reader has marked as read.
///
/// Stored as a flat list of `Libro|capítulo` keys rather than a map per book:
/// the whole Bible is 1189 chapters, so even a reader who finishes it holds a
/// list small enough to rewrite wholesale on every change.
class ReadChaptersLocalDataSource {
  ReadChaptersLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  Set<String> readAll() => _prefs.getStringList(_readChaptersKey)?.toSet() ?? <String>{};

  Future<void> writeAll(Set<String> keys) =>
      _prefs.setStringList(_readChaptersKey, keys.toList());
}
