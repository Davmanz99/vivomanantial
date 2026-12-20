import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/features/auth/domain/entities/app_user.dart';
import 'package:vivo_manantial/features/auth/domain/repositories/auth_repository.dart';
import 'package:vivo_manantial/features/auth/presentation/providers/auth_providers.dart';
import 'package:vivo_manantial/features/quizzes/domain/entities/live_session.dart';
import 'package:vivo_manantial/features/quizzes/domain/entities/quiz.dart';
import 'package:vivo_manantial/features/quizzes/domain/repositories/quiz_repository.dart';
import 'package:vivo_manantial/features/quizzes/presentation/pages/host_session_page.dart';
import 'package:vivo_manantial/features/quizzes/presentation/pages/play_session_page.dart';
import 'package:vivo_manantial/features/quizzes/presentation/providers/quiz_providers.dart';
import 'package:vivo_manantial/features/quizzes/presentation/widgets/quiz_widgets.dart';

const _item = QuizItem(
  kind: QuizItemKind.multiple,
  prompt: 'Pista: ZARZA. ¿Quién es?',
  options: ['Noé', 'Moisés'],
  correctIndex: 1,
);

const _players = [
  LivePlayer(userId: 'a', nickname: 'Ana', score: 0),
  LivePlayer(userId: 'b', nickname: 'Beto', score: 0),
];

class _FakeAuth implements AuthRepository {
  _FakeAuth(this.currentUser);

  @override
  final AppUser? currentUser;
  @override
  bool get isAvailable => true;
  @override
  Stream<AppUser?> authStateChanges() => const Stream.empty();
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> sendMagicLink(String email) async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> deleteAccount() async {}
}

class _FakeLive implements LiveSessionRepository {
  _FakeLive({LiveStatus status = LiveStatus.lobby, int index = -1, String? target})
      : session = _make(status, index, target);

  static LiveSession _make(LiveStatus status, int index, String? target) => LiveSession(
        id: 's',
        quizId: 'q',
        hostId: 'h',
        code: 'ABC234',
        status: status,
        currentIndex: index,
        questionCount: 3,
        secondsPerQuestion: 60,
        questionStartedAt: DateTime.now(),
        targetUserId: target,
      );

  LiveSession session;
  int answers = 0;
  final calls = <String>[];
  final _changes = StreamController<LiveSession?>.broadcast();

  void move(LiveStatus status, int index, String? target) {
    session = _make(status, index, target);
    _changes.add(session);
  }

  @override
  Future<LiveSession> advance(String sessionId) async {
    calls.add('advance');
    session.status == LiveStatus.question
        ? move(LiveStatus.reveal, session.currentIndex, session.targetUserId)
        : move(LiveStatus.question, session.currentIndex + 1, null);
    return session;
  }

  @override
  Future<LiveSession> askPlayer(String sessionId, String userId) async {
    calls.add('ask $userId');
    move(LiveStatus.question, session.currentIndex + 1, userId);
    return session;
  }

  @override
  Stream<LiveSession?> watch(String sessionId) async* {
    yield session;
    yield* _changes.stream;
  }

  @override
  Stream<List<LivePlayer>> watchPlayers(String sessionId) => Stream.value(_players);

  @override
  Future<int> answerCount(String sessionId, int index) async => answers;

  @override
  Future<LiveQuestion?> currentQuestion(String sessionId) async => LiveQuestion(
        index: session.currentIndex,
        kind: _item.kind,
        prompt: _item.prompt,
        options: _item.options,
        image: 'https://example.com/zarza.png',
      );

  @override
  Future<void> answer(String sessionId, int index, int choice) async => calls.add('answer $choice');

  @override
  Future<LiveSession> start(String quizId) async => session;
  @override
  Future<String> join(String code, String nickname) async => 's';
  @override
  Future<void> finish(String sessionId) async {}
}

Future<void> _pump(WidgetTester tester, _FakeLive live, Widget page,
    {String me = 'h', Size size = const Size(900, 2400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      liveSessionRepositoryProvider.overrideWithValue(live),
      authRepositoryProvider.overrideWithValue(
        _FakeAuth(AppUser(id: me, email: '$me@example.com')),
      ),
      quizProvider.overrideWith(
        (ref, id) async => const Quiz(id: 'q', title: 'x', questions: [_item, _item, _item]),
      ),
    ],
    child: MaterialApp(home: page),
  ));
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('the organizer points a question at one player', (tester) async {
    final live = _FakeLive();
    await _pump(tester, live, const HostSessionPage(sessionId: 's'));

    await tester.tap(find.text('Beto'));
    await tester.pump();
    await tester.tap(find.textContaining('Comenzar'));
    await tester.pump();
    await tester.pump();

    expect(live.calls, ['ask b']);
    expect(find.text('Responde Beto'), findsOneWidget);
    expect(find.text('Esperando la respuesta de Beto'), findsOneWidget);

    // One answer is all a directed question waits for.
    live.answers = 1;
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    await tester.pump();
    expect(live.calls, ['ask b', 'advance']);

    // The choice doesn't stick: the next one is for everyone again.
    await tester.tap(find.text('Siguiente pregunta'));
    await tester.pump();
    await tester.pump();
    expect(live.calls, ['ask b', 'advance', 'advance']);
    expect(find.text('Responde Beto'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('only the chosen player can answer', (tester) async {
    final live = _FakeLive(status: LiveStatus.question, index: 0, target: 'b');
    await _pump(tester, live, const PlaySessionPage(sessionId: 's'), me: 'a');

    expect(find.text('Esta pregunta es para Beto.'), findsOneWidget);
    await tester.tap(find.text('Moisés'));
    await tester.pump();
    expect(live.calls, isEmpty);
    await tester.pumpWidget(const SizedBox());

    await _pump(tester, live, const PlaySessionPage(sessionId: 's'), me: 'b');
    expect(find.text('¡Te toca a ti!'), findsOneWidget);
    await tester.tap(find.text('Moisés'));
    await tester.pump();
    expect(live.calls, ['answer 1']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a question for everyone can be answered by anyone', (tester) async {
    final live = _FakeLive(status: LiveStatus.question, index: 0);
    await _pump(tester, live, const PlaySessionPage(sessionId: 's'), me: 'a');
    await tester.tap(find.text('Moisés'));
    await tester.pump();
    expect(live.calls, ['answer 1']);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (size, beside) in [(const Size(1280, 720), true), (const Size(375, 700), false)]) {
    testWidgets('picture and answers fit at $size', (tester) async {
      final live = _FakeLive(status: LiveStatus.question, index: 0, target: 'a');
      await _pump(tester, live, const PlaySessionPage(sessionId: 's'), me: 'a', size: size);

      final picture = tester.getRect(find.byType(QuizImage));
      final last = tester.getRect(find.byType(AnswerTile).last);
      expect(picture.right <= last.left, beside);
      expect(last.bottom, lessThan(size.height));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
