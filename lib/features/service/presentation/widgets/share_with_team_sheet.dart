import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/services/share_service.dart';
import '../../../auth/presentation/pages/account_page.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/shared_service_remote_data_source.dart';
import '../../domain/entities/service_order.dart';
import '../providers/shared_service_providers.dart';

/// Shares the open service with the team — musicians, whoever reads, whoever
/// runs the projector — as a link and a QR code. They see it read-only and
/// always up to date, with or without the app and without an account.
class ShareWithTeamSheet extends ConsumerStatefulWidget {
  const ShareWithTeamSheet({required this.order, super.key});

  final ServiceOrder order;

  static Future<void> show(BuildContext context, ServiceOrder order) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => ShareWithTeamSheet(order: order),
    );
  }

  @override
  ConsumerState<ShareWithTeamSheet> createState() => _ShareWithTeamSheetState();
}

class _ShareWithTeamSheetState extends ConsumerState<ShareWithTeamSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on SharedServiceFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final signedIn = ref.watch(authUserProvider) != null;
    final available = ref.watch(authRepositoryProvider).isAvailable;
    final code = ref.watch(sharedServicesProvider)[widget.order.id];
    final controller = ref.read(sharedServicesProvider.notifier);

    final Widget body;
    if (!available) {
      body = const Text('Esta versión de la app no puede compartir cultos.');
    } else if (!signedIn) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Para compartir el culto con tu equipo necesitas entrar con tu cuenta. '
            'Quienes lo reciben no necesitan cuenta.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              context.push(AccountPage.route);
            },
            icon: const Icon(Icons.login),
            label: const Text('Entrar con mi cuenta'),
          ),
        ],
      );
    } else if (code == null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tu equipo recibe un enlace para ver este culto: los cantos, las lecturas y '
            'el orden. Lo ven siempre actualizado mientras tú lo editas, y no pueden '
            'cambiarlo.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : () => _run(() => controller.share(widget.order)),
            icon: _busy
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.group_outlined),
            label: const Text('Crear enlace para el equipo'),
          ),
        ],
      );
    } else {
      final url = sharedServiceUrl(code);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(data: url, size: 200, backgroundColor: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Código $code',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(letterSpacing: 2),
          ),
          const SizedBox(height: 4),
          Text(
            'Los cambios que hagas se ven en el enlace a los pocos segundos.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => ShareService.share(
              '${widget.order.name}: $url',
              subject: widget.order.name,
            ),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Enviar el enlace'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              await ShareService.copy(url);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Enlace copiado')));
              }
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copiar el enlace'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => _run(() => controller.stop(widget.order.id)),
            child: const Text('Dejar de compartir'),
          ),
        ],
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Compartir con el equipo', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(widget.order.name, style: textTheme.bodyMedium),
            const SizedBox(height: 16),
            body,
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
    );
  }
}
