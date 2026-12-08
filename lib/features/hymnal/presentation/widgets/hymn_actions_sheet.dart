import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../favorites/domain/entities/saved_item.dart';
import '../../../favorites/presentation/providers/saved_items_providers.dart';
import '../../domain/entities/hymn.dart';

/// The actions available on one stanza, opened by tapping it in the reader.
///
/// The mirror image of the Bible's verse sheet: the same four choices, in the
/// same order, reached with the same gesture. Sharing a single stanza is what
/// people actually forward — the whole hymn stays one tap further down.
class HymnActionsSheet extends ConsumerWidget {
  const HymnActionsSheet({
    required this.hymn,
    required this.stanza,
    required this.savedItem,
    super.key,
  });

  final Hymn hymn;

  /// The stanza's text, exactly as it is sung — the bundled lyrics already
  /// carry their own "1.- " numbering, so nothing is added to it here.
  final String stanza;

  /// Saving is per hymn, not per stanza, so the page hands down the same item
  /// its toolbar bookmark toggles.
  final SavedItem savedItem;

  static Future<void> show(
    BuildContext context, {
    required Hymn hymn,
    required String stanza,
    required SavedItem savedItem,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => HymnActionsSheet(
        hymn: hymn,
        stanza: stanza,
        savedItem: savedItem,
      ),
    );
  }

  String get _heading => 'Himno ${hymn.number} · ${hymn.title}';

  String _stanzaText() => ShareService.compose(body: stanza, heading: _heading);

  String _fullText() => ShareService.compose(body: hymn.verses.join('\n\n'), heading: _heading);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSaved = ref.watch(isSavedProvider(savedItem.key));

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
      // plus the stanza preview do not fit, and the last one would be cut off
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
                    _heading,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    stanza,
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
              title: Text(isSaved ? 'Quitar de guardados' : 'Guardar himno'),
              onTap: () {
                final nowSaved = ref.read(savedItemsProvider.notifier).toggle(savedItem);
                closeWith(nowSaved ? 'Guardado' : 'Quitado de guardados');
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Copiar estrofa'),
              onTap: () {
                ShareService.copy(_stanzaText());
                closeWith('Copiado');
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Compartir estrofa'),
              onTap: () {
                Navigator.of(context).pop();
                ShareService.share(_stanzaText(), subject: _heading);
              },
            ),
            ListTile(
              leading: const Icon(Icons.library_music_outlined),
              title: const Text('Compartir himno completo'),
              onTap: () {
                Navigator.of(context).pop();
                ShareService.share(_fullText(), subject: _heading);
              },
            ),
          ],
        ),
      ),
    );
  }
}
