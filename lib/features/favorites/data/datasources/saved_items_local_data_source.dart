import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/saved_item.dart';
import '../../domain/saved_verse.dart';

const _savedItemsKey = 'saved_items';

/// Persists "Mis guardados" as a list of JSON strings in [SharedPreferences],
/// mirroring how the rest of the app stores preferences. The list is small by
/// nature (a reader saves dozens of items, not thousands), so a full rewrite
/// on every change costs nothing and keeps the storage format trivial.
class SavedItemsLocalDataSource {
  SavedItemsLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  List<SavedItem> readAll() {
    final raw = _prefs.getStringList(_savedItemsKey);
    if (raw == null) return const [];

    final items = <SavedItem>[];
    for (final entry in raw) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is! Map<String, dynamic>) continue;
        final item = SavedItem.tryFromJson(decoded);
        // Read-time repair, not a rewrite: an entry saved by an older build
        // stored a route that stops at the chapter.
        if (item != null) items.add(restoreVerseAnchor(item));
      } on FormatException {
        // Unreadable entry — skip it rather than lose every other save.
        continue;
      }
    }
    return items;
  }

  Future<void> writeAll(List<SavedItem> items) {
    return _prefs.setStringList(
      _savedItemsKey,
      items.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }
}
