import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../favorites/domain/saved_verse.dart';
import '../../../favorites/presentation/providers/saved_items_providers.dart';
import '../../../notes/domain/verse_note.dart';
import '../../../notes/presentation/providers/notes_providers.dart';
import '../../../notes/presentation/widgets/verse_note_editor.dart';
import '../../../service/domain/entities/service_item.dart';
import '../../../service/presentation/providers/service_order_providers.dart';
import '../../../strong/domain/strong_code.dart';
import '../../domain/entities/bible_verse.dart';

/// The actions available on a single verse, opened by long-pressing it in
/// the reader.
///
/// A sheet rather than extra icons per row: the reader is a wall of text
/// where every persistent control competes with the reading, and a plain tap
/// is already spoken for by the narrator.
class VerseActionsSheet extends ConsumerWidget {
  const VerseActionsSheet({
    required this.verse,
    required this.onListen,
    this.onListenUntil,
    this.onNote,
    super.key,
  });

  final BibleVerse verse;
  final VoidCallback onListen;

  /// "Escuchar desde aquí hasta…": asks where the passage ends.
  final VoidCallback? onListenUntil;

  /// Where the note is written, when the screen has its own place for it. By
  /// default it opens over the text.
  final VoidCallback? onNote;

  static Future<void> show(
    BuildContext context, {
    required BibleVerse verse,
    required VoidCallback onListen,
    VoidCallback? onListenUntil,
    VoidCallback? onNote,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      // Scrollable: at the enlarged sizes the actions outgrow half a screen.
      isScrollControlled: true,
      builder: (context) => VerseActionsSheet(
        verse: verse,
        onListen: onListen,
        onListenUntil: onListenUntil,
        onNote: onNote,
      ),
    );
  }

  String _shareText() => ShareService.compose(body: verse.text, reference: verse.reference);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final item = savedVerse(
      book: verse.book,
      chapter: verse.chapter,
      number: verse.number,
      text: verse.text,
    );
    final isSaved = ref.watch(isSavedProvider(item.key));

    // The passage as a point of the order, carrying its own text so the
    // pulpit projects it without reopening the book file.
    final serviceItem = ServiceItem(
      kind: ServiceItemKind.verse,
      id: '${verse.book}|${verse.chapter}|${verse.number}',
      title: verse.reference,
      route: item.route,
      slides: [ServiceBlock(text: verse.text, label: verse.reference)],
    );
    final isInService = ref.watch(isInServiceProvider(serviceItem.key));

    final at = (book: verse.book, chapter: verse.chapter, verse: verse.number);
    final hasNote = ref.watch(noteProvider(verseNoteKey(at))) != null;

    void closeWith(String message) {
      Navigator.of(context).pop();
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
    }

    return SafeArea(
      // Scrollable because a sheet is capped at a fraction of the screen: on
      // a short screen — or with the system font scaled up — four actions
      // plus the verse preview do not fit, and the last one would be cut off
      // rather than reachable.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    verse.reference,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    verse.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      fontFamilyFallback: AppTheme.scriptureFontFallback,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
              title: Text(isSaved ? 'Quitar de guardados' : 'Guardar'),
              onTap: () {
                final nowSaved = ref.read(savedItemsProvider.notifier).toggle(item);
                closeWith(nowSaved ? 'Guardado' : 'Quitado de guardados');
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text(hasNote ? 'Ver mi nota' : 'Escribir una nota'),
              onTap: () {
                final navigator = Navigator.of(context)..pop();
                onNote == null ? VerseNoteEditor.show(navigator.context, at) : onNote!();
              },
            ),
            ListTile(
              leading: Icon(
                isInService ? Icons.playlist_add_check_rounded : Icons.playlist_add_rounded,
              ),
              title: Text(isInService ? 'Quitar del culto' : 'Añadir al orden del culto'),
              onTap: () {
                final nowIn = ref.read(serviceOrderProvider.notifier).toggle(serviceItem);
                closeWith(nowIn ? 'Añadido al orden del culto' : 'Quitado del orden');
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Copiar'),
              onTap: () {
                ShareService.copy(_shareText());
                closeWith('Copiado');
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Compartir'),
              onTap: () {
                Navigator.of(context).pop();
                ShareService.share(_shareText(), subject: verse.reference);
              },
            ),
            ListTile(
              leading: const Icon(Icons.headphones_rounded),
              title: const Text('Escuchar desde aquí'),
              onTap: () {
                Navigator.of(context).pop();
                onListen();
              },
            ),
            if (onListenUntil != null)
              ListTile(
                leading: const Icon(Icons.format_list_numbered_rounded),
                title: const Text('Escuchar desde aquí hasta…'),
                onTap: () {
                  Navigator.of(context).pop();
                  onListenUntil!();
                },
              ),
            ListTile(
              leading: const Icon(Icons.translate),
              title: const Text('Números de Strong'),
              onTap: () {
                Navigator.of(context).pop();
                context.push(strongVerseRoute(
                  book: verse.book,
                  chapter: verse.chapter,
                  verse: verse.number,
                ));
              },
            ),
          ],
        ),
      ),
    );
  }
}
