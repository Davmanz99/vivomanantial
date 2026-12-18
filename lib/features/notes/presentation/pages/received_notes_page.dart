import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/app_back_button.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/note_link_codec.dart';
import '../../domain/verse_note.dart';
import '../providers/notes_providers.dart';
import '../providers/verse_notes_providers.dart';
import '../widgets/verse_note_card.dart';
import 'verse_notes_page.dart';

/// Notes someone sent, opened from their link.
///
/// Shown before they are kept: opening a link should never add anything to
/// the reader's own notes by itself.
class ReceivedNotesPage extends ConsumerWidget {
  const ReceivedNotesPage({required this.data, super.key});

  final String data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = NoteLinkCodec.decode(data);

    String? textOf(VerseRef at) {
      final book = ref.watch(bibleBookProvider(at.book)).valueOrNull ?? const [];
      for (final verse in book) {
        if (verse.chapter == at.chapter && verse.number == at.verse) return verse.text;
      }
      return null;
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: Text(notes == null || notes.length == 1 ? 'Nota recibida' : 'Notas recibidas'),
      ),
      body: notes == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No se pudo leer este enlace. Puede que haya llegado incompleto: '
                  'pide que te lo envíen de nuevo.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 8, 4, 12),
                  child: Text(
                    'Guárdala para tenerla en tu Biblia. Si ya escribiste algo en el mismo '
                    'versículo, se añade debajo sin borrar lo tuyo.',
                  ),
                ),
                for (final note in notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: VerseNoteCard(note: note, verseText: textOf(note.at)),
                  ),
              ],
            ),
      floatingActionButton: notes == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                ref.read(notesProvider.notifier).addReceived(notes);
                // Replaced, so going back does not offer to save them again.
                context.pushReplacement(VerseNotesPage.route);
              },
              icon: const Icon(Icons.library_add_outlined),
              label: const Text('Guardar en mis notas'),
            ),
    );
  }
}
