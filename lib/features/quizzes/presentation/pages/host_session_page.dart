import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../shared/widgets/async_value_view.dart';
import '../../domain/entities/live_session.dart';
import '../../domain/entities/quiz.dart';
import '../providers/quiz_providers.dart';
import '../widgets/quiz_widgets.dart';

/// The organizer's screen, meant for a projector or a phone held up to the
/// room: the QR to join, then each question with its countdown, the answer
/// and the scores.
///
/// This device drives the game. When the time runs out, or everyone has
/// answered, it reveals the answer on its own; moving on to the next
/// question is a tap, so the organizer can comment on the answer first.
class HostSessionPage extends ConsumerStatefulWidget {
  const HostSessionPage({required this.sessionId, super.key});

  static String routeFor(String sessionId) => '/quizzes/partida/$sessionId';

  final String sessionId;

  @override
  ConsumerState<HostSessionPage> createState() => _HostSessionPageState();
}

class _HostSessionPageState extends ConsumerState<HostSessionPage> {
  Timer? _ticker;
  int _answered = 0;
  int? _revealedFor;
  bool _busy = false;

  /// Who the next question is for; null for everyone.
  String? _target;
  DateTime _lastPoll = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _tick() async {
    if (!mounted) return;
    final session = ref.read(liveSessionProvider(widget.sessionId)).valueOrNull;
    if (session == null || session.status != LiveStatus.question) {
      setState(() {});
      return;
    }

    final now = DateTime.now();
    if (now.difference(_lastPoll) > const Duration(seconds: 2)) {
      _lastPoll = now;
      try {
        final count = await ref
            .read(liveSessionRepositoryProvider)!
            .answerCount(widget.sessionId, session.currentIndex);
        if (mounted) _answered = count;
      } catch (_) {
        // Only a progress hint; the next poll will try again.
      }
    }

    final players = ref.read(livePlayersProvider(widget.sessionId)).valueOrNull ?? const [];
    final expected = session.targetUserId == null ? players.length : 1;
    final everyoneAnswered = players.isNotEmpty && _answered >= expected;
    if ((session.secondsLeft(now) == 0 || everyoneAnswered) &&
        _revealedFor != session.currentIndex) {
      _revealedFor = session.currentIndex;
      await _advance();
    }
    if (mounted) setState(() {});
  }

  /// Opens the next question, for the chosen player or for everyone.
  Future<void> _next(LiveSession session) =>
      _advance(target: session.isLastQuestion ? null : _target);

  Future<void> _advance({String? target}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final repository = ref.read(liveSessionRepositoryProvider)!;
      final session = target == null
          ? await repository.advance(widget.sessionId)
          : await repository.askPlayer(widget.sessionId, target);
      if (session.status == LiveStatus.question) {
        _target = null;
        _answered = 0;
        _lastPoll = DateTime.fromMillisecondsSinceEpoch(0);
      }
    } catch (error) {
      if (mounted) showQuizError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _close(LiveSession? session) async {
    if (session != null && session.status != LiveStatus.finished) {
      final sure = await confirmAction(
        context,
        title: '¿Terminar la partida?',
        message: 'Los jugadores verán el resultado tal como va ahora.',
        confirm: 'Terminar',
      );
      if (!sure) return;
      try {
        await ref.read(liveSessionRepositoryProvider)!.finish(widget.sessionId);
      } catch (_) {}
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final sessionValue = ref.watch(liveSessionProvider(widget.sessionId));
    final session = sessionValue.valueOrNull;

    return PopScope(
      canPop: session == null || session.status == LiveStatus.finished,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(session);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Terminar',
            onPressed: () => _close(session),
          ),
          title: Text(session == null ? 'Partida' : 'Partida ${session.code}'),
        ),
        body: AsyncValueView(
          value: sessionValue,
          data: (context, session) {
            if (session == null) return const Center(child: Text('La partida ya no existe.'));
            final quiz = ref.watch(quizProvider(session.quizId));
            return AsyncValueView(
              value: quiz,
              data: (context, quiz) => _body(context, session, quiz),
            );
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, LiveSession session, Quiz quiz) {
    final players = ref.watch(livePlayersProvider(widget.sessionId)).valueOrNull ?? const [];

    return switch (session.status) {
      LiveStatus.lobby => _Lobby(
          session: session,
          quiz: quiz,
          players: players,
          busy: _busy,
          target: _target,
          onTarget: (userId) => setState(() => _target = userId),
          onStart: () => _next(session),
        ),
      LiveStatus.question || LiveStatus.reveal => _QuestionView(
          session: session,
          item: quiz.questions[session.currentIndex.clamp(0, quiz.questions.length - 1)],
          players: players,
          answered: _answered,
          busy: _busy,
          target: _target,
          onTarget: (userId) => setState(() => _target = userId),
          onAdvance: () => session.status == LiveStatus.reveal ? _next(session) : _advance(),
        ),
      LiveStatus.finished => _Final(players: players, onClose: () => _close(session)),
    };
  }
}

class _Lobby extends StatelessWidget {
  const _Lobby({
    required this.session,
    required this.quiz,
    required this.players,
    required this.busy,
    required this.target,
    required this.onTarget,
    required this.onStart,
  });

  final LiveSession session;
  final Quiz quiz;
  final List<LivePlayer> players;
  final bool busy;
  final String? target;
  final ValueChanged<String?> onTarget;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Text(
          quiz.title,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: scheme.onSurface),
        ),
        const SizedBox(height: 6),
        Text(
          'Escanea el código con la cámara del celular para entrar.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        Center(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: QrImageView(
              data: quizJoinUrl(session.code),
              size: 240,
              backgroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'o entra a Juegos → Quiz en vivo → Unirme con el código',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        SelectableText(
          session.code,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            letterSpacing: 8,
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          players.isEmpty
              ? 'Esperando jugadores…'
              : '${players.length} ${players.length == 1 ? 'jugador' : 'jugadores'}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: scheme.onSurface),
        ),
        const SizedBox(height: 10),
        if (players.isNotEmpty)
          _TargetPicker(
            title: '¿Para quién es la primera pregunta?',
            players: players,
            target: target,
            onTarget: onTarget,
          ),
        const SizedBox(height: 24),
        FilledButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: Text(
            'Comenzar (${session.questionCount} '
            '${session.questionCount == 1 ? 'pregunta' : 'preguntas'})',
          ),
          onPressed: players.isEmpty || busy ? null : onStart,
        ),
      ],
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.session,
    required this.item,
    required this.players,
    required this.answered,
    required this.busy,
    required this.target,
    required this.onTarget,
    required this.onAdvance,
  });

  final LiveSession session;
  final QuizItem item;
  final List<LivePlayer> players;
  final int answered;
  final bool busy;
  final String? target;
  final ValueChanged<String?> onTarget;
  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final revealed = session.status == LiveStatus.reveal;
    final ranked = rankPlayers(players);
    final turn = nicknameOf(players, session.targetUserId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Pregunta ${session.currentIndex + 1} de ${session.questionCount}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (!revealed)
              CountdownRing(
                secondsLeft: session.secondsLeft(DateTime.now()),
                total: session.secondsPerQuestion,
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (turn != null) ...[
          TurnBanner(text: 'Responde $turn'),
          const SizedBox(height: 12),
        ],
        Text(
          item.prompt,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: scheme.onSurface),
        ),
        const SizedBox(height: 18),
        PictureAndAnswers(
          image: item.image,
          answers: [
            for (var i = 0; i < item.options.length; i++)
              AnswerTile(
                index: i,
                text: item.options[i],
                state: !revealed
                    ? AnswerTileState.normal
                    : i == item.correctIndex
                        ? AnswerTileState.correct
                        : AnswerTileState.dimmed,
              ),
          ],
        ),
        if (revealed && item.reference != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.menu_book_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                item.reference!,
                style: TextStyle(fontWeight: FontWeight.w700, color: scheme.primary),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        if (!revealed) ...[
          Text(
            turn != null
                ? 'Esperando la respuesta de $turn'
                : '$answered de ${players.length} respondieron',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: busy ? null : onAdvance,
            child: const Text('Mostrar respuesta ya'),
          ),
        ] else ...[
          Text(
            'Puntajes',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: scheme.onSurface),
          ),
          const SizedBox(height: 10),
          Leaderboard(
            limit: 5,
            ranked: [
              for (final p in ranked) (nickname: p.nickname, score: p.score, userId: p.userId),
            ],
          ),
          if (!session.isLastQuestion) ...[
            const SizedBox(height: 16),
            _TargetPicker(
              title: '¿Para quién es la siguiente?',
              players: players,
              target: target,
              onTarget: onTarget,
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : onAdvance,
            child: Text(session.isLastQuestion ? 'Ver resultados' : 'Siguiente pregunta'),
          ),
        ],
      ],
    );
  }
}

/// Chips to point the next question at one player, or at everyone.
class _TargetPicker extends StatelessWidget {
  const _TargetPicker({
    required this.title,
    required this.players,
    required this.target,
    required this.onTarget,
  });

  final String title;
  final List<LivePlayer> players;
  final String? target;
  final ValueChanged<String?> onTarget;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: scheme.onSurface),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Todos'),
              selected: target == null,
              onSelected: (_) => onTarget(null),
            ),
            for (final player in players)
              ChoiceChip(
                label: Text(player.nickname),
                selected: target == player.userId,
                onSelected: (_) => onTarget(player.userId),
              ),
          ],
        ),
      ],
    );
  }
}

class _Final extends StatelessWidget {
  const _Final({required this.players, required this.onClose});

  final List<LivePlayer> players;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ranked = rankPlayers(players);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const Text('🏆', textAlign: TextAlign.center, style: TextStyle(fontSize: 56)),
        Text(
          ranked.isEmpty ? 'Fin de la partida' : '¡Ganó ${ranked.first.nickname}!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: scheme.onSurface),
        ),
        const SizedBox(height: 20),
        Leaderboard(
          ranked: [
            for (final p in ranked) (nickname: p.nickname, score: p.score, userId: p.userId)
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: onClose, child: const Text('Cerrar')),
      ],
    );
  }
}
