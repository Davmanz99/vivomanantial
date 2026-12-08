import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../providers/quiz_providers.dart';
import '../widgets/quiz_widgets.dart';
import 'play_session_page.dart';

/// Kept while the reader goes to sign in, so the game they scanned is waiting
/// for them when they come back (see `PendingQuizJoin`).
const pendingQuizCodeKey = 'pending_quiz_code';

/// Where the QR code lands: the game's code, filled in from the link, and the
/// name to play under.
class JoinQuizPage extends ConsumerStatefulWidget {
  const JoinQuizPage({this.initialCode = '', super.key});

  static const route = '/unirse';

  final String initialCode;

  @override
  ConsumerState<JoinQuizPage> createState() => _JoinQuizPageState();
}

class _JoinQuizPageState extends ConsumerState<JoinQuizPage> {
  late final _code = TextEditingController(text: widget.initialCode.toUpperCase());
  final _nickname = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authUserProvider);
    _nickname.text = user?.firstName ?? user?.displayName ?? '';
  }

  @override
  void dispose() {
    _code.dispose();
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final code = _code.text.trim().toUpperCase();
    final nickname = _nickname.text.trim();
    if (code.length != 6) {
      showQuizError(context, 'El código tiene 6 letras y números.');
      return;
    }
    if (nickname.isEmpty) {
      showQuizError(context, 'Escribe el nombre con el que quieres aparecer.');
      return;
    }
    setState(() => _busy = true);
    try {
      final sessionId = await ref.read(liveSessionRepositoryProvider)!.join(code, nickname);
      if (mounted) context.pushReplacement(PlaySessionPage.routeFor(sessionId));
    } catch (error) {
      if (mounted) showQuizError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authUserProvider);
    if (user != null && _nickname.text.isEmpty) {
      _nickname.text = user.firstName ?? '';
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: const Text('Unirme a un quiz'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const PageHeader(
            eyebrow: 'Quiz en vivo',
            title: 'Entra a la partida',
            subtitle: 'El código está bajo el QR en la pantalla del organizador.',
          ),
          const SizedBox(height: 20),
          if (user == null)
            QuizSignInRequired(
              message: 'Para jugar, entra con tu correo o con Google. '
                  'Después vuelves aquí con el código ya puesto.',
              onSignIn: () {
                final code = _code.text.trim();
                if (code.isNotEmpty) {
                  ref.read(sharedPreferencesProvider).setString(pendingQuizCodeKey, code);
                }
              },
            )
          else ...[
            TextField(
              controller: _code,
              maxLength: 6,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                TextInputFormatter.withFunction(
                  (old, value) => value.copyWith(text: value.text.toUpperCase()),
                ),
              ],
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 6),
              textAlign: TextAlign.center,
              decoration: const InputDecoration(labelText: 'Código', counterText: ''),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nickname,
              maxLength: 30,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Tu nombre en la partida'),
              onSubmitted: (_) => _join(),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.login),
              label: const Text('Entrar a la partida'),
              onPressed: _busy ? null : _join,
            ),
          ],
        ],
      ),
    );
  }
}
