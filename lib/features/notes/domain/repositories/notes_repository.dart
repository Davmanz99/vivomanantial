import '../entities/note.dart';

/// Reads and writes the reader's apuntes. Synchronous on the read side for the
/// same reason as the saved list: the notes already sit in preferences loaded
/// before `runApp`, so opening a lesson can draw its note in the first frame
/// instead of flashing an empty editor over text the reader already wrote.
abstract class NotesRepository {
  List<Note> load();

  Future<void> save(List<Note> notes);
}
