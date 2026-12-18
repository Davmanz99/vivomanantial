import 'package:flutter/material.dart';

import '../../domain/verse_note.dart';
import 'notes_section.dart';
import 'send_notes_sheet.dart';

/// The editor of the note on one verse.
class VerseNoteEditor extends StatelessWidget {
  // Keyed by its verse, so moving to another one closes this note and opens
  // that one instead of reusing the editor.
  VerseNoteEditor({required this.at}) : super(key: ValueKey(at));

  final VerseRef at;

  /// Opens the editor over whatever is on screen, such as the Bible reader.
  static Future<void> show(BuildContext context, VerseRef at) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => Padding(
        // Keeps the field above the keyboard.
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: VerseNoteEditor(at: at),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = '${at.book} ${at.chapter}:${at.verse}';
    return NotesSection(
      contentKey: verseNoteKey(at),
      title: label,
      heading: 'Mi nota de $label',
      hintText: 'Escribe aquí tu nota de este versículo…',
      onShare: (text) => SendNotesSheet.show(context, [VerseNote(at, text)]),
    );
  }
}
