import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/text_normalizer.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../bible/domain/bible_reader_route.dart';
import '../../domain/verse_note.dart';
import '../providers/verse_notes_providers.dart';
import '../widgets/send_notes_sheet.dart';
import '../widgets/verse_note_card.dart';

/// Every note the reader has left on a verse, chapter by chapter.
class VerseNotesPage extends ConsumerStatefulWidget {
  const VerseNotesPage({super.key});

  static const route = '/notas';

  @override
  ConsumerState<VerseNotesPage> createState() => _VerseNotesPageState();
}

class _VerseNotesPageState extends ConsumerState<VerseNotesPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(VerseRef at) =>
      context.push(bibleReaderRoute(book: at.book, chapter: at.chapter, verse: at.verse));

  List<Widget> _rows(List<VerseNote> notes) {
    final chapters = <String, List<VerseNote>>{};
    for (final note in notes) {
      (chapters[note.chapterLabel] ??= []).add(note);
    }
    return [
      for (final MapEntry(key: chapter, value: inChapter) in chapters.entries) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: SectionHeading(
            title: chapter,
            actionLabel: inChapter.length > 1 ? 'Compartir las ${inChapter.length}' : null,
            onAction: () => SendNotesSheet.show(context, inChapter),
          ),
        ),
        for (final note in inChapter)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: VerseNoteCard(
              note: note,
              onTap: () => _open(note.at),
              onShare: () => SendNotesSheet.show(context, [note]),
            ),
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(verseNotesProvider);
    final rows = _rows([
      for (final note in all)
        if (matchesQuery(note.label, _search.text) || matchesQuery(note.text, _search.text)) note,
    ]);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: const Text('Notas de versículos'),
      ),
      body: all.isEmpty
          ? const _Empty()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: SearchField(
                    controller: _search,
                    hintText: 'Buscar en tus notas…',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                Expanded(
                  child: rows.isEmpty
                      ? const Center(child: Text('No hay notas con esas palabras.'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                          itemCount: rows.length,
                          itemBuilder: (context, index) => rows[index],
                        ),
                ),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_note, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            const Text(
              'Aún no tienes notas. Toca un versículo en la Biblia para escribir la primera.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
