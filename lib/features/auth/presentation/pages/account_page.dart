import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/legal_links.dart';

import '../../../../shared/widgets/app_back_button.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../providers/auth_providers.dart';

/// "Cuenta": signing in when nobody is, and who is signed in when someone is.
///
/// One page for both, switching on its own as the session changes, so that
/// coming back from Google or from the e-mailed link lands the reader on
/// the result of what they just did — no second screen to find.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  static const route = '/cuenta';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/settings'),
        title: const Text('Cuenta'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user == null) const _SignInOptions() else _SignedIn(user: user),
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(privacyPolicyUrl),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.privacy_tip_outlined),
              label: const Text('Política de privacidad'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignedIn extends ConsumerStatefulWidget {
  const _SignedIn({required this.user});

  final AppUser user;

  @override
  ConsumerState<_SignedIn> createState() => _SignedInState();
}

class _SignedInState extends ConsumerState<_SignedIn> {
  bool _busy = false;

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).signOut();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAccount() async {
    final colorScheme = Theme.of(context).colorScheme;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar tu cuenta?'),
        content: const Text(
          'Se borran para siempre tu progreso guardado en la nube, tu iglesia, '
          'los quizzes que creaste y tus partidas. No se puede deshacer.\n\n'
          'Lo que está guardado solo en este teléfono, como tus favoritos, se queda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar cuenta'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;

    // Kept before the await: once the account is gone this card leaves the
    // screen, but the page and its messenger stay.
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).deleteAccount();
      messenger.showSnackBar(const SnackBar(content: Text('Tu cuenta fue eliminada.')));
    } on AuthFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.account_circle, size: 64),
            const SizedBox(height: 8),
            Text(user.label, style: textTheme.titleLarge, textAlign: TextAlign.center),
            if (user.email != null && user.email != user.label) ...[
              const SizedBox(height: 4),
              Text(user.email!, style: textTheme.bodyMedium, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 16),
            const Text(
              'Tu lectura, tus apuntes, tus guardados, tus cultos, tu progreso en los '
              'juegos y el color de la app se guardan en esta cuenta. Entra con ella en '
              'otro teléfono o en la web y tendrás todo igual.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _busy ? null : _signOut,
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _deleteAccount,
              style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
              child: const Text('Eliminar cuenta'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignInOptions extends ConsumerStatefulWidget {
  const _SignInOptions();

  @override
  ConsumerState<_SignInOptions> createState() => _SignInOptionsState();
}

class _SignInOptionsState extends ConsumerState<_SignInOptions> {
  final _emailController = TextEditingController();
  bool _busy = false;

  /// The address the link went to, once it has been sent. Kept on screen so
  /// the reader knows where to look — and can spot a typo in it.
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendLink() async {
    final email = _emailController.text.trim();
    if (!_looksLikeEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe tu correo completo, por ejemplo nombre@gmail.com.')),
      );
      return;
    }
    await _run(() async {
      await ref.read(authRepositoryProvider).sendMagicLink(email);
      if (mounted) setState(() => _sentTo = email);
    });
  }

  static bool _looksLikeEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Entra con tu cuenta', style: textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Con una cuenta, tu lectura, tus apuntes, tus guardados, tus cultos y '
          'tu progreso en los juegos quedan guardados: si cambias de teléfono o '
          'entras desde la web, está todo ahí. Lo que ya tienes en este teléfono '
          'se sube al entrar. Sin cuenta, la app funciona igual que siempre.',
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _busy
              ? null
              : () => _run(() => ref.read(authRepositoryProvider).signInWithGoogle()),
          icon: const Icon(Icons.login),
          label: const Text('Continuar con Google'),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('o con tu correo', style: textTheme.bodySmall),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _emailController,
          enabled: !_busy,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _sendLink(),
          decoration: const InputDecoration(
            labelText: 'Correo electrónico',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: _busy ? null : _sendLink,
          icon: const Icon(Icons.mail_outline),
          label: const Text('Enviarme un enlace para entrar'),
        ),
        if (_sentTo != null) ...[
          const SizedBox(height: 16),
          Card(
            color: colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                // Same device on purpose: the link carries half of a secret
                // whose other half stayed on the device that asked for it.
                'Te enviamos un enlace a $_sentTo. Ábrelo desde este mismo '
                'dispositivo para entrar. Si no llega en unos minutos, revisa '
                'la carpeta de spam.',
                style: TextStyle(color: colorScheme.onSecondaryContainer),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
