import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/service_item.dart';
import '../providers/service_order_providers.dart';

/// The "añadir al orden del culto" toggle, sized for the [ReaderToolbar]
/// beside the bookmark.
///
/// Deliberately next to saving and separate from it: saving is personal and
/// permanent, the order is for one service and gets emptied afterwards. The
/// same hymn is very often both.
///
/// Takes the fully-built [item] because the order stores a snapshot of the
/// text it will project — see [ServiceItem] — and the reader is the only
/// place that already has the stanzas in hand.
class AddToServiceButton extends ConsumerWidget {
  const AddToServiceButton({
    required this.item,
    this.addTooltip = 'Añadir al orden del culto',
    super.key,
  });

  final ServiceItem item;

  /// What the tooltip says while the entry is *not* in the order, so a screen
  /// can name what it adds ("Añadir himno al culto").
  final String addTooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final isIn = ref.watch(isInServiceProvider(item.key));

    return IconButton(
      icon: Icon(
        isIn ? Icons.playlist_add_check_rounded : Icons.playlist_add_rounded,
        size: 22,
        color: isIn ? colorScheme.primary : null,
      ),
      tooltip: isIn ? 'Quitar del orden del culto' : addTooltip,
      onPressed: () {
        final nowIn = ref.read(serviceOrderProvider.notifier).toggle(item);
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(nowIn ? 'Añadido al orden del culto' : 'Quitado del orden'),
            duration: const Duration(seconds: 3),
            // The order lives on another screen, so the confirmation is the
            // one moment where getting there is a single tap.
            action: nowIn
                ? SnackBarAction(
                    label: 'Ver',
                    onPressed: () => context.push('/culto'),
                  )
                : null,
          ),
        );
      },
    );
  }
}
