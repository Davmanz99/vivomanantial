import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../domain/study_resources.dart';
import '../providers/study_providers.dart';
import 'note_card.dart';
import 'study_sources.dart';

/// The commentary on the open chapter, the selected verse's first.
class NotesTool extends ConsumerWidget {
  const NotesTool({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(studyPlaceProvider);

    return AsyncValueView(
      value: ref.watch(bookNotesProvider(place.bookNumber)),
      data: (context, book) {
        final chapter = [
          for (final note in book.commentary)
            if (note.touchesChapter(place.chapter)) note,
        ];
        final verse = place.verse;
        // The narrowest note first: it is the one about this very verse.
        final onVerse = <StudyNote>[
          if (verse != null)
            for (final note in chapter.reversed)
              if (note.covers(place.chapter, verse)) note,
        ];
        final rest = [
          for (final note in chapter)
            if (!onVerse.contains(note)) note,
        ];
        final muted = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);

        final items = <Widget>[
          if (book.tyndale.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Las notas versículo a versículo de ${place.book} aún no están publicadas en '
                'español. Estas son las de Biblica, por pasajes.',
                style: muted,
              ),
            ),
          if (verse != null) ...[
            SectionHeading(title: place.label),
            const SizedBox(height: 10),
            if (onVerse.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('No hay una nota para este versículo.', style: muted),
              ),
            for (final note in onVerse) NoteCard(note: note, highlighted: true),
            const SizedBox(height: 10),
          ],
          if (rest.isNotEmpty) ...[
            SectionHeading(title: verse == null ? place.chapterLabel : 'Resto del capítulo'),
            const SizedBox(height: 10),
            for (final note in rest) NoteCard(note: note),
          ],
          const StudySourceNote('Traducción publicada sin revisión editorial'),
        ];

        return ListView.builder(
          // A new place starts from the top, where its own notes are.
          key: ValueKey(place),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: items.length,
          itemBuilder: (context, index) => items[index],
        );
      },
    );
  }
}
