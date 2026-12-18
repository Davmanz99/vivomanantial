import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../data/datasources/shared_service_remote_data_source.dart';
import '../../domain/entities/service_item.dart';
import '../print/print_service_sheet.dart';
import '../providers/service_order_providers.dart';
import '../providers/shared_service_providers.dart';
import 'pulpit_page.dart';
import 'service_order_page.dart';

/// A service someone shared with their team, opened from the link or QR.
///
/// Read-only and always current: it checks for changes every half minute
/// while it is open, so the musicians see a song the leader just added
/// without having to do anything.
class SharedServicePage extends ConsumerStatefulWidget {
  const SharedServicePage({required this.code, super.key});

  final String code;

  @override
  ConsumerState<SharedServicePage> createState() => _SharedServicePageState();
}

class _SharedServicePageState extends ConsumerState<SharedServicePage> {
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(
      const Duration(seconds: 30),
      (_) => ref.invalidate(sharedServiceProvider(widget.code)),
    );
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(sharedServiceProvider(widget.code));
    // Keeps showing the last version while a refresh is on its way, rather
    // than flashing a spinner every 30 seconds.
    final shared = async.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: Text(shared?.order.name ?? 'Culto compartido'),
        actions: [
          if (shared != null && shared.order.items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: 'Descargar el orden en PDF',
              onPressed: () => downloadServiceSheet(
                context,
                items: shared.order.items,
                heading: shared.order.name,
              ),
            ),
          if (shared != null)
            IconButton(
              icon: const Icon(Icons.library_add_outlined),
              tooltip: 'Guardar una copia en mis cultos',
              onPressed: () => _saveCopy(context, shared),
            ),
        ],
      ),
      body: switch (async) {
        _ when shared != null => _SharedOrderView(shared: shared, code: widget.code),
        AsyncError(:final error) => SharedServiceMessage(
            icon: Icons.cloud_off_outlined,
            text: error is SharedServiceFailure
                ? error.message
                : 'No se pudo abrir el culto compartido.',
            onRetry: () => ref.invalidate(sharedServiceProvider(widget.code)),
          ),
        AsyncData() => const SharedServiceMessage(
            icon: Icons.link_off,
            text: 'Este culto ya no está compartido. Pídele a quien lo preparó un enlace nuevo.',
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
      floatingActionButton: shared == null || shared.order.items.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                // The pulpit only reads the open service's points, so it can
                // run a shared one untouched by putting it in their place.
                builder: (_) => ProviderScope(
                  overrides: [serviceItemsProvider.overrideWithValue(shared.order.items)],
                  child: const PulpitPage(),
                ),
              )),
              icon: const Icon(Icons.slideshow_outlined),
              label: const Text('Seguir en pantalla completa'),
            ),
    );
  }

  void _saveCopy(BuildContext context, SharedService shared) {
    ref.read(serviceOrderProvider.notifier).addCopy(shared.order);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text('Guardaste una copia de ${shared.order.name} en tus cultos.'),
      action: SnackBarAction(
        label: 'Abrir',
        onPressed: () => context.push(ServiceOrderPage.route),
      ),
    ));
  }
}

class _SharedOrderView extends StatelessWidget {
  const _SharedOrderView({required this.shared, required this.code});

  final SharedService shared;
  final String code;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final items = shared.order.items;
    final updated = shared.updatedAt;
    final minute = updated.minute.toString().padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text(
            'Actualizado el ${updated.day}/${updated.month} a las ${updated.hour}:$minute · '
            'se actualiza solo',
            style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Todavía no tiene nada. Aparecerá aquí cuando lo preparen.'),
          ),
        for (var index = 0; index < items.length; index++)
          SharedServiceRow(item: items[index], index: index),
      ],
    );
  }
}

/// One point of a service that came from someone else: read-only.
class SharedServiceRow extends StatelessWidget {
  const SharedServiceRow({required this.item, required this.index, super.key});

  final ServiceItem item;
  final int index;

  String? get _detail {
    final references =
        item.noteCitations.map((block) => block.label).whereType<String>().join(' · ');
    if (references.isNotEmpty) return references;
    return item.subtitle;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final detail = _detail;
    final route = item.route;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      color: AppTheme.panelBackground(colorScheme),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          radius: 15,
          backgroundColor: colorScheme.primaryContainer,
          child: Text(
            '${index + 1}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        title: Text(item.title),
        subtitle: detail == null ? null : Text(detail),
        // A hymn or a passage opens where it lives in the app, so the
        // musicians get the whole lyrics, not just the title.
        trailing: route == null ? null : const Icon(Icons.chevron_right),
        onTap: route == null ? null : () => context.push(route),
      ),
    );
  }
}

/// What a service that cannot be shown says instead.
class SharedServiceMessage extends StatelessWidget {
  const SharedServiceMessage({required this.icon, required this.text, this.onRetry, super.key});

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
            ],
          ],
        ),
      ),
    );
  }
}
