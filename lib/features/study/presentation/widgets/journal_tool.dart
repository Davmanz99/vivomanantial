import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/section_heading.dart';
import '../../../notes/presentation/pages/verse_notes_page.dart';
import '../../../notes/presentation/providers/verse_notes_providers.dart';
import '../../../notes/presentation/widgets/notes_section.dart';
import '../../../notes/presentation/widgets/send_notes_sheet.dart';
import '../../../notes/presentation/widgets/verse_note_card.dart';
import '../../../notes/presentation/widgets/verse_note_editor.dart';
import '../../domain/study_place.dart';
import '../providers/study_providers.dart';

/// The reader's own notes: on the selected verse, on the others of the
/// chapter, and on the chapter as a whole. All of them are kept and synced
/// like the ones taken in a class.
class JournalTool extends ConsumerWidget {
  const JournalTool({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(studyPlaceProvider);
    final verse = place.verse;
    final notes =
        ref.watch(chapterVerseNotesProvider((book: place.book, chapter: place.chapter)));
    final others = [
      for (final note in notes)
        if (note.at.verse != verse) note,
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (verse == null)
            const Text('Toca un versículo para escribir una nota en él.')
          else
            VerseNoteEditor(at: (book: place.book, chapter: place.chapter, verse: verse)),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 22),
            SectionHeading(
              title: 'Notas en ${place.chapterLabel}',
              actionLabel: notes.length > 1 ? 'Compartir las ${notes.length}' : null,
              onAction: () => SendNotesSheet.show(context, notes),
            ),
            const SizedBox(height: 8),
            for (final note in others)
              VerseNoteCard(
                note: note,
                onShare: () => SendNotesSheet.show(context, [note]),
                onTap: () => ref
                    .read(studyPlaceProvider.notifier)
                    .open(StudyPlace(place.book, place.chapter, note.at.verse)),
              ),
          ],
          const SizedBox(height: 22),
          NotesSection(
            key: ValueKey(place.chapterLabel),
            contentKey: 'study#${place.book}|${place.chapter}',
            title: place.chapterLabel,
            heading: 'Apuntes de todo ${place.chapterLabel}',
            hintText: 'Escribe aquí tus apuntes de ${place.chapterLabel}…',
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            icon: const Icon(Icons.edit_note),
            label: const Text('Todas mis notas de versículos'),
            onPressed: () => context.push(VerseNotesPage.route),
          ),
        ],
      ),
    );
  }
}
