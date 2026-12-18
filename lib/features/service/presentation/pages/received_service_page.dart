import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/app_back_button.dart';
import '../providers/received_service_providers.dart';
import '../providers/service_order_providers.dart';
import 'service_order_page.dart';
import 'shared_service_page.dart';

/// A copy of a service someone sent, opened from its link.
///
/// Shown before it is kept: opening a link should never add anything to the
/// reader's own services by itself.
class ReceivedServicePage extends ConsumerWidget {
  const ReceivedServicePage({required this.data, super.key});

  final String data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(receivedServiceProvider(data));
    final order = async.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: Text(order?.name ?? 'Culto recibido'),
      ),
      body: order != null
          ? ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Text(
                    'Te enviaron este orden del culto. Guárdalo para cambiarlo a tu gusto: '
                    'el de quien te lo envió no cambia.',
                  ),
                ),
                for (var index = 0; index < order.items.length; index++)
                  SharedServiceRow(item: order.items[index], index: index),
              ],
            )
          : async.isLoading
              ? const Center(child: CircularProgressIndicator())
              : const SharedServiceMessage(
                  icon: Icons.link_off,
                  text: 'No se pudo leer este enlace. Puede que haya llegado incompleto: '
                      'pide que te lo envíen de nuevo.',
                ),
      floatingActionButton: order == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                ref.read(serviceOrderProvider.notifier).addCopy(order);
                // Replaced, so going back does not offer to save it again.
                context.pushReplacement(ServiceOrderPage.route);
              },
              icon: const Icon(Icons.library_add_outlined),
              label: const Text('Guardar en mis cultos'),
            ),
    );
  }
}
