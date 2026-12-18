import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../quizzes/presentation/providers/quiz_providers.dart' show quizWebAppUrl;
import '../../domain/note_link_codec.dart';
import '../../domain/verse_note.dart';
import 'notes_providers.dart';

/// Every note on a verse, in the order of the Bible.
final verseNotesProvider = Provider<List<VerseNote>>((ref) {
  return [for (final note in ref.watch(notesProvider).values) VerseNote.of(note)].nonNulls.toList()
    ..sort(VerseNote.compare);
});

final chapterVerseNotesProvider =
    Provider.autoDispose.family<List<VerseNote>, ({String book, int chapter})>((ref, chapter) {
  return [
    for (final note in ref.watch(verseNotesProvider))
      if (note.at.book == chapter.book && note.at.chapter == chapter.chapter) note,
  ];
});

/// The in-app route that opens notes someone sent.
String receivedNotesRoute(String data) => '/nota/$data';

/// The link that sends a copy of [notes]: it opens in the app where it is
/// installed, and in the web version everywhere else. `null` when they are
/// too long for one.
String? notesCopyUrl(List<VerseNote> notes) {
  final data = NoteLinkCodec.encode(notes);
  return data == null ? null : '$quizWebAppUrl#${receivedNotesRoute(data)}';
}

extension ReceiveVerseNotes on NotesController {
  /// Keeps [received] beside whatever was already written on those verses.
  void addReceived(List<VerseNote> received) {
    for (final note in received) {
      final key = verseNoteKey(note.at);
      final written = noteFor(key)?.text;
      final merged = mergeNoteText(written, note.text);
      if (merged != written) write(key, merged);
    }
  }
}
