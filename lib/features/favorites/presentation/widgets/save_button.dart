import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/saved_item.dart';
import '../providers/saved_items_providers.dart';

/// The bookmark toggle shown in a detail screen's app bar.
///
/// Takes the fully-built [item] rather than an id because saving stores a
/// snapshot — see [SavedItem] — and the detail screen is the only place that
/// already knows the title, preview and destination.
class SaveButton extends ConsumerWidget {
  const SaveButton({required this.item, super.key});

  final SavedItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaved = ref.watch(isSavedProvider(item.key));

    return IconButton(
      icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
      tooltip: isSaved ? 'Quitar de guardados' : 'Guardar',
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
