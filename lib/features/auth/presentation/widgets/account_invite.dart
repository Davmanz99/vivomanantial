import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
import '../pages/account_page.dart';
import '../providers/auth_providers.dart';

/// Set once the reader has been asked whether they want an account, whatever
/// they answered. The question is asked once per install, never again.
const accountInviteSeenKey = 'account_invite_seen';

/// Asks, once, whether the reader wants an account — with "invitado" as a
/// full answer, not a lesser one.
///
/// Wraps the home screen. Nothing is shown when this build has no backend,
/// when someone is already signed in, or once the question has been asked:
/// the app must never stand between a reader and the Bible to sell them an
/// account. A guest can sign in later from Ajustes → Cuenta, and what they
/// read as a guest goes with them into the account.
class AccountInvite extends ConsumerStatefulWidget {
  const AccountInvite({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AccountInvite> createState() => _AccountInviteState();
}

class _AccountInviteState extends ConsumerState<AccountInvite> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAsk());
  }

  Future<void> _maybeAsk() async {
    if (!mounted) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final shouldAsk = ref.read(authRepositoryProvider).isAvailable &&
        ref.read(authUserProvider) == null &&
        !(prefs.getBool(accountInviteSeenKey) ?? false);
    if (!shouldAsk) return;

    // Recorded before asking, so closing the app mid-question doesn't bring
    // it back on the next launch.
    await prefs.setBool(accountInviteSeenKey, true);
    if (!mounted) return;

    final wantsAccount = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _InviteSheet(),
    );
    if (wantsAccount == true && mounted) context.push(AccountPage.route);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _InviteSheet extends StatelessWidget {
  const _InviteSheet();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('¿Quieres guardar tu progreso?', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Con una cuenta, tu lectura, tus apuntes, tus guardados y tus cultos '
              'quedan guardados y los tienes en otro teléfono o en la web. También puedes usar la app como '
              'invitado, sin cuenta, y entrar más adelante desde Ajustes.',
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.login),
              label: const Text('Entrar o crear cuenta'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Continuar como invitado'),
            ),
          ],
        ),
      ),
    );
  }
}
