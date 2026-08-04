import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../favorites/domain/saved_verse.dart';
import '../../../favorites/presentation/providers/saved_items_providers.dart';
import '../../domain/entities/bible_verse.dart';

/// The actions available on a single verse, opened by long-pressing it in
/// the reader.
///
/// A sheet rather than extra icons per row: the reader is a wall of text
/// where every persistent control competes with the reading, and a plain tap
/// is already spoken for by the narrator.
class VerseActionsSheet extends ConsumerWidget {
  const VerseActionsSheet({required this.verse, required this.onListen, super.key});

  final BibleVerse verse;
  final VoidCallback onListen;

  static Future<void> show(
    BuildContext context, {
    required BibleVerse verse,
    required VoidCallback onListen,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => VerseActionsSheet(verse: verse, onListen: onListen),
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

    void closeWith(String message) {
      Navigator.of(context).pop();
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
    }

    return SafeArea(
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
        ],
      ),
    );
  }
}
