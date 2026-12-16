import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
import '../../../sync/domain/sync_record.dart';
import '../../../sync/record_sync.dart';
import '../../data/datasources/notes_local_data_source.dart';
import '../../data/repositories/notes_repository_impl.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/notes_repository.dart';

final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  return NotesRepositoryImpl(NotesLocalDataSource(ref.watch(sharedPreferencesProvider)));
});

final notesProvider = NotifierProvider<NotesController, Map<String, Note>>(NotesController.new);

/// Owns the apuntes, keyed by content so a lesson screen can look up its own
/// note without scanning the list. Synchronous throughout, like the saved
/// list: the data is already in preferences, so writing a note updates the
/// state in the same frame and the persistence is fire-and-forget.
///
/// With an account, the apuntes also follow the reader to every device: each
/// note is one record in the account, and the most recent edit wins.
class NotesController extends Notifier<Map<String, Note>> with SyncedRecords {
  @override
  String get syncKind => 'note';

  @override
  Map<String, Note> build() {
    watchAccount();
    return {
      for (final note in ref.watch(notesRepositoryProvider).load()) note.contentKey: note,
    };
  }

  Note? noteFor(String contentKey) => state[contentKey];

  /// Writes [text] as the note for [contentKey].
  ///
  /// Blank text removes the entry instead of storing an empty note: clearing
  /// the editor is how a reader deletes apuntes they no longer want, and an
  /// empty record would keep the "guardado" line on screen with nothing under
  /// it. Returns whether anything is left, so the caller can word its
  /// confirmation without re-reading.
  bool write(String contentKey, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      remove(contentKey);
      return false;
    }

    final note = Note(contentKey: contentKey, text: trimmed, updatedAt: DateTime.now());
    _commit({...state, contentKey: note});
    syncChanged(upserts: {contentKey: note.toJson()});
    return true;
  }

  void remove(String contentKey) {
    if (!state.containsKey(contentKey)) return;
    _commit({...state}..remove(contentKey));
    syncChanged(deletes: [contentKey]);
  }

  @override
  Map<String, LocalRecord> syncSnapshot() => {
        for (final note in state.values) note.contentKey: LocalRecord(note.toJson(), note.updatedAt),
      };

  @override
  void syncApply(Map<String, Map<String, dynamic>> live) {
    _commit({
      for (final json in live.values)
        if (Note.tryFromJson(json) case final note?) note.contentKey: note,
    });
  }

  void _commit(Map<String, Note> notes) {
    state = notes;
    ref.read(notesRepositoryProvider).save(notes.values.toList());
  }
}

/// The note for one piece of content. A family so an open lesson rebuilds only
/// when its own apuntes change, not on every note written anywhere.
final noteProvider = Provider.family<Note?, String>((ref, contentKey) {
  return ref.watch(notesProvider)[contentKey];
});
