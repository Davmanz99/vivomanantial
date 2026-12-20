import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_value_view.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/live_session.dart';
import '../providers/quiz_providers.dart';
import '../widgets/quiz_widgets.dart';

/// A player's phone during a live game: waiting in the room, the answer
/// buttons while a question is open, whether they got it, and the final
/// ranking.
class PlaySessionPage extends ConsumerStatefulWidget {
  const PlaySessionPage({required this.sessionId, super.key});

  static String routeFor(String sessionId) => '/quizzes/jugar/$sessionId';

  final String sessionId;

  @override
  ConsumerState<PlaySessionPage> createState() => _PlaySessionPageState();
}

class _PlaySessionPageState extends ConsumerState<PlaySessionPage> {
  Timer? _ticker;

  /// What was last fetched, and for which index and status, so a change of
  /// either fetches again (the answer only comes with the reveal).
  LiveQuestion? _question;
  String? _questionKey;

  /// The answer this player chose, per question index.
  final _choices = <int, int>{};
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _syncQuestion(LiveSession session) {
    if (session.currentIndex < 0) return;
    final key = '${session.currentIndex}-${session.status.name}';
    if (key == _questionKey) return;
    _questionKey = key;
    ref.read(liveSessionRepositoryProvider)!.currentQuestion(widget.sessionId).then((question) {
      if (mounted && _questionKey == key) setState(() => _question = question);
    }).catchError((Object error) {
      if (mounted) showQuizError(context, error);
    });
  }

  Future<void> _answer(LiveSession session, int choice) async {
    if (_choices.containsKey(session.currentIndex) || _sending) return;
    setState(() {
      _sending = true;
      _choices[session.currentIndex] = choice;
    });
    try {
      await ref
          .read(liveSessionRepositoryProvider)!
          .answer(widget.sessionId, session.currentIndex, choice);
    } catch (error) {
      if (mounted) showQuizError(context, error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionValue = ref.watch(liveSessionProvider(widget.sessionId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Salir',
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Quiz en vivo'),
      ),
      body: AsyncValueView(
        value: sessionValue,
        data: (context, session) {
          if (session == null) return const Center(child: Text('La partida ya no existe.'));
          _syncQuestion(session);
          return _body(context, session);
        },
      ),
    );
  }

  Widget _body(BuildContext context, LiveSession session) {
    final scheme = Theme.of(context).colorScheme;
    final me = ref.watch(authUserProvider)?.id;
    final players = ref.watch(livePlayersProvider(widget.sessionId)).valueOrNull ?? const [];
    final ranked = rankPlayers(players);
    final myIndex = ranked.indexWhere((p) => p.userId == me);
    final myScore = myIndex < 0 ? 0 : ranked[myIndex].score;

    Widget scoreLine() => Text(
          myIndex < 0 ? '' : 'Vas en el lugar ${myIndex + 1} con $myScore puntos',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: scheme.primary),
        );

    switch (session.status) {
      case LiveStatus.lobby:
        return _Centered(children: [
          const Text('🙌', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 10),
          Text(
            '¡Estás dentro!',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: scheme.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            'Espera a que el organizador comience.\n'
            '${players.length} ${players.length == 1 ? 'jugador' : 'jugadores'} en la sala.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.4, color: scheme.onSurfaceVariant),
          ),
        ]);

      case LiveStatus.question:
      case LiveStatus.reveal:
        final question = _question;
        if (question == null || question.index != session.currentIndex) {
          return const Center(child: CircularProgressIndicator());
        }
        final revealed = session.status == LiveStatus.reveal && question.correctIndex != null;
        final chosen = _choices[session.currentIndex];
        final secondsLeft = session.secondsLeft(DateTime.now());
        final myTurn = session.isFor(me);
        final turn = nicknameOf(players, session.targetUserId) ?? 'otra persona';
        final canAnswer = myTurn && !revealed && chosen == null && secondsLeft > 0;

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
                  CountdownRing(secondsLeft: secondsLeft, total: session.secondsPerQuestion),
              ],
            ),
            const SizedBox(height: 12),
            if (session.targetUserId != null) ...[
              TurnBanner(text: myTurn ? '¡Te toca a ti!' : 'Responde $turn'),
              const SizedBox(height: 12),
            ],
            Text(
              question.prompt,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: scheme.onSurface),
            ),
            const SizedBox(height: 18),
            PictureAndAnswers(
              image: question.image,
              answers: [
                for (var i = 0; i < question.options.length; i++)
                  AnswerTile(
                    index: i,
                    text: question.options[i],
                    onTap: canAnswer ? () => _answer(session, i) : null,
                    state: revealed
                        ? i == question.correctIndex
                            ? AnswerTileState.correct
                            : i == chosen
                                ? AnswerTileState.wrong
                                : AnswerTileState.dimmed
                        : chosen == null
                            ? AnswerTileState.normal
                            : i == chosen
                                ? AnswerTileState.chosen
                                : AnswerTileState.dimmed,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (!revealed)
              Text(
                !myTurn
                    ? 'Esta pregunta es para $turn.'
                    : chosen != null
                        ? 'Respuesta enviada. Espera el resultado…'
                        : secondsLeft == 0
                            ? 'Se acabó el tiempo.'
                            : 'Toca tu respuesta.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
              )
            else ...[
              Text(
                !myTurn
                    ? 'Era el turno de $turn.'
                    : chosen == null
                        ? 'No alcanzaste a responder.'
                        : chosen == question.correctIndex
                            ? '¡Correcto! 🎉'
                            : 'Esta vez no.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: scheme.onSurface),
              ),
              if (question.reference != null) ...[
                const SizedBox(height: 6),
                Text(
                  question.reference!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700, color: scheme.primary),
                ),
              ],
              const SizedBox(height: 8),
              scoreLine(),
            ],
          ],
        );

      case LiveStatus.finished:
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            const Text('🏁', textAlign: TextAlign.center, style: TextStyle(fontSize: 56)),
            Text(
              myIndex == 0 ? '¡Ganaste!' : 'Fin de la partida',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: scheme.onSurface),
            ),
            const SizedBox(height: 6),
            scoreLine(),
            const SizedBox(height: 20),
            Leaderboard(
              highlightUserId: me,
              ranked: [
                for (final p in ranked) (nickname: p.nickname, score: p.score, userId: p.userId),
              ],
            ),
          ],
        );
    }
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}
