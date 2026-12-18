import 'package:flutter/material.dart';

import '../../../../core/services/share_service.dart';
import '../../domain/entities/service_item.dart';
import '../../domain/entities/service_order.dart';
import '../providers/received_service_providers.dart';
import 'share_with_team_sheet.dart';

/// Every way of getting the open service to someone else, side by side, so
/// the difference between them — a copy of their own, a text to read, a link
/// that stays up to date — is read before choosing.
class SendServiceSheet extends StatelessWidget {
  const SendServiceSheet({required this.order, super.key});

  final ServiceOrder order;

  static Future<void> show(BuildContext context, ServiceOrder order) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SendServiceSheet(order: order),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = order.items.isNotEmpty;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Enviar «${order.name}»',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (!hasItems)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('Añade algo al culto para poder enviar una copia.'),
              ),
            ListTile(
              enabled: hasItems,
              leading: const Icon(Icons.send_outlined),
              title: const Text('Enviar una copia'),
              subtitle: const Text(
                'Un enlace para guardarlo en su app y editarlo. Incluye tus apuntes. '
                'No hace falta cuenta.',
              ),
              onTap: () {
                Navigator.of(context).pop();
                ShareService.share(
                  'Te envío el orden del culto «${order.name}». '
                  'Ábrelo en Vivo Manantial:\n${serviceCopyUrl(order)}',
                  subject: order.name,
                );
              },
            ),
            ListTile(
              enabled: hasItems,
              leading: const Icon(Icons.copy),
              title: const Text('Copiar el enlace de la copia'),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(context).pop();
                await ShareService.copy(serviceCopyUrl(order));
                messenger.showSnackBar(const SnackBar(content: Text('Enlace copiado')));
              },
            ),
            ListTile(
              enabled: hasItems,
              leading: const Icon(Icons.notes),
              title: const Text('Enviar como texto'),
              subtitle: const Text('La lista para leerla en el mensaje, sin abrir nada.'),
              onTap: () {
                Navigator.of(context).pop();
                ShareService.share(serviceOrderAsText(order.items), subject: order.name);
              },
            ),
            ListTile(
              leading: const Icon(Icons.group_outlined),
              title: const Text('Compartir con el equipo'),
              subtitle: const Text(
                'Un enlace de solo lectura que se actualiza cuando tú lo cambias.',
              ),
              onTap: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                ShareWithTeamSheet.show(navigator.context, order);
              },
            ),
          ],
        ),
      ),
    );
  }
}
