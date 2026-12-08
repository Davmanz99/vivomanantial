import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/saved_item.dart';
import '../providers/saved_items_providers.dart';

/// The bookmark toggle every screen saves with.
///
/// Sized and tinted for the [ReaderToolbar] rather than for an app bar: the
/// hymnal, the temario and the Expositor all put saving in the same strip
/// above the text, so the control has to look and behave the same in each.
///
/// Takes the fully-built [item] rather than an id because saving stores a
/// snapshot — see [SavedItem] — and the detail screen is the only place that
/// already knows the title, preview and destination.
class SaveButton extends ConsumerWidget {
  const SaveButton({required this.item, this.saveTooltip = 'Guardar', super.key});

  final SavedItem item;

  /// What the tooltip says while the item is *not* saved, so a screen can name
  /// what it is saving ("Guardar himno"). Removing it always reads the same.
  final String saveTooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSaved = ref.watch(isSavedProvider(item.key));

    return IconButton(
      icon: Icon(
        isSaved ? Icons.bookmark : Icons.bookmark_border,
        size: 21,
        color: isSaved ? colorScheme.primary : null,
      ),
      tooltip: isSaved ? 'Quitar de guardados' : saveTooltip,
      onPressed: () {
        final nowSaved = ref.read(savedItemsProvider.notifier).toggle(item);
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(nowSaved ? 'Guardado' : 'Quitado de guardados'),
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }
}
