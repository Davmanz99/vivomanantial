import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/auth/domain/entities/app_user.dart';
import 'package:vivo_manantial/features/auth/domain/repositories/auth_repository.dart';
import 'package:vivo_manantial/features/auth/presentation/providers/auth_providers.dart';
import 'package:vivo_manantial/features/quizzes/domain/entities/live_session.dart';
import 'package:vivo_manantial/features/quizzes/domain/entities/quiz.dart';
import 'package:vivo_manantial/features/quizzes/presentation/pages/join_quiz_page.dart';
import 'package:vivo_manantial/features/quizzes/presentation/pages/quizzes_page.dart';
import 'package:vivo_manantial/features/quizzes/presentation/providers/quiz_providers.dart';
import 'package:vivo_manantial/features/quizzes/presentation/quiz_links.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

class _FakeAuth implements AuthRepository {
  _FakeAuth([this._user]);

  final AppUser? _user;

  @override
  bool get isAvailable => true;
  @override
  AppUser? get currentUser => _user;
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

const _question = QuizItem(
  kind: QuizItemKind.multiple,
  prompt: '¿Quién construyó el arca?',
  options: ['Noé', 'Moisés', 'Abraham'],
  correctIndex: 0,
  reference: 'Génesis 6:14',
);

void main() {
  group('a quiz is ready to play', () {
    test('when it has a title and complete questions', () {
      expect(quizProblems(const Quiz(title: 'El arca', questions: [_question])), isEmpty);
    });

    test('not without a title or questions', () {
      expect(
        quizProblems(const Quiz()),
        ['Ponle un título al quiz.', 'Agrega al menos una pregunta.'],
      );
    });

    test('not with a blank question or a blank answer', () {
      final problems = quizProblems(Quiz(title: 'x', questions: [
        _question.copyWith(prompt: ' '),
        _question.copyWith(options: ['Noé', '']),
      ]));
      expect(problems, [
        'Pregunta 1: escribe la pregunta.',
        'Pregunta 2: hay una respuesta en blanco.',
      ]);
    });

    test('not with too many answers or a correct one that is not there', () {
      final problems = quizProblems(Quiz(title: 'x', questions: [
        _question.copyWith(options: ['a', 'b', 'c', 'd', 'e']),
        _question.copyWith(correctIndex: 3),
      ]));
      expect(problems, [
        'Pregunta 1: debe tener entre 2 y 4 respuestas.',
        'Pregunta 2: marca la respuesta correcta.',
      ]);
    });
  });

  test('true or false always offers the same two answers', () {
    final item = _question.copyWith(correctIndex: 2).withKind(QuizItemKind.trueFalse);
    expect(item.options, trueFalseOptions);
    expect(item.correctIndex, 1);
    expect(item.withKind(QuizItemKind.multiple).options, trueFalseOptions);
  });

  test('a question survives the trip to the database and back', () {
    final json = _question.toJson();
    expect(json['kind'], 'multiple');
    expect(json['reference'], 'Génesis 6:14');
    final back = QuizItem.fromRow({...json, 'position': 0});
    expect(back.prompt, _question.prompt);
    expect(back.options, _question.options);
    expect(back.correctIndex, 0);
    expect(back.reference, 'Génesis 6:14');
  });

  test('a picture is saved with its question, survives a change of kind, and must be https', () {
    final item = _question.copyWith(image: quizDrawingUrl('arpa'));
    expect(QuizItem.fromRow(item.toJson()).image, endsWith('/quiz/arpa.webp'));
    expect(item.withKind(QuizItemKind.trueFalse).image, item.image);
    expect(quizProblems(Quiz(title: 'x', questions: [item, item.copyWith(image: '')])), isEmpty);
    expect(
      quizProblems(Quiz(title: 'x', questions: [item.copyWith(image: 'foto.jpg')])),
      ['Pregunta 1: el enlace de la imagen debe empezar con https://'],
    );
  });

  test('every drawing offered is published with the web', () {
    for (final name in quizDrawings.keys) {
      expect(File('web/quiz/$name.webp').existsSync(), isTrue, reason: name);
    }
  });

  test('a quiz row loads its questions in order, or only their count in lists', () {
    final full = Quiz.fromRow({
      'id': 'q1',
      'title': 'El arca',
      'status': 'ready',
      'seconds_per_question': 30,
      'quiz_questions': [
        {..._question.toJson(), 'position': 1, 'prompt': 'Segunda'},
        {..._question.toJson(), 'position': 0, 'prompt': 'Primera'},
      ],
    });
    expect(full.questions.map((q) => q.prompt), ['Primera', 'Segunda']);
    expect(full.status, QuizStatus.ready);
    expect(full.secondsPerQuestion, 30);

    final listed = Quiz.fromRow({
      'id': 'q1',
      'title': 'El arca',
      'quiz_questions': [
        {'position': 0},
        {'position': 1},
        {'position': 2},
      ],
    });
    expect(listed.questions, isEmpty);
    expect(listed.size, 3);
  });

  group('live game', () {
    final started = DateTime.utc(2026, 12, 8, 10);
    LiveSession session({LiveStatus status = LiveStatus.question}) => LiveSession(
          id: 's',
          quizId: 'q',
          hostId: 'h',
          code: 'ABC234',
          status: status,
          currentIndex: 0,
          questionCount: 3,
          secondsPerQuestion: 20,
          questionStartedAt: started,
        );

    test('counts down from the server time and stops at zero', () {
      expect(session().secondsLeft(started), 20);
      expect(session().secondsLeft(started.add(const Duration(milliseconds: 4500))), 16);
      expect(session().secondsLeft(started.add(const Duration(minutes: 1))), 0);
      expect(session(status: LiveStatus.reveal).secondsLeft(started), 0);
    });

    test('ranks by score, keeping the join order on a tie', () {
      final ranked = rankPlayers(const [
        LivePlayer(userId: 'a', nickname: 'Ana', score: 500),
        LivePlayer(userId: 'b', nickname: 'Beto', score: 900),
        LivePlayer(userId: 'c', nickname: 'Caro', score: 500),
      ]);
      expect(ranked.map((p) => p.nickname), ['Beto', 'Ana', 'Caro']);
    });

    test('the QR points to the web version with the code', () {
      expect(
        quizJoinUrl('ABC234'),
        'https://davmanz99.github.io/vivomanantial/#/unirse?codigo=ABC234',
      );
    });
  });

  test('the app opens the join screen only for a quiz QR link', () {
    expect(quizRouteFromLink(Uri.parse(quizJoinUrl('ABC234'))), '/unirse?codigo=ABC234');
    expect(quizRouteFromLink(Uri.parse('https://davmanz99.github.io/vivomanantial/')), isNull);
    expect(
      quizRouteFromLink(Uri.parse('https://davmanz99.github.io/vivomanantial/#/bible')),
      isNull,
    );
    expect(quizRouteFromLink(Uri.parse('https://example.com/vivomanantial/#/unirse')), isNull);
    expect(quizRouteFromLink(Uri.parse('vivomanantial://login?code=x')), isNull);
  });

  group('without an account', () {
    late SharedPreferences prefs;

    Future<void> pump(WidgetTester tester, String location) async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      final router = GoRouter(initialLocation: location, routes: [
        GoRoute(path: QuizzesPage.route, builder: (context, state) => const QuizzesPage()),
        GoRoute(
          path: JoinQuizPage.route,
          builder: (context, state) => JoinQuizPage(initialCode: state.uri.queryParameters['codigo'] ?? ''),
        ),
        GoRoute(path: '/cuenta', builder: (context, state) => const Text('Cuenta')),
      ]);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(_FakeAuth()),
        ],
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('the quizzes ask to sign in first', (tester) async {
      await pump(tester, QuizzesPage.route);

      expect(find.text('Entra con tu cuenta'), findsOneWidget);
      expect(find.text('Crear quiz'), findsNothing);
    });

    testWidgets('a scanned code waits while the player signs in', (tester) async {
      await pump(tester, quizJoinRoute('ABC234'));
      expect(find.text('Entrar a la partida'), findsNothing);

      await tester.tap(find.text('Entrar o crear cuenta'));
      await tester.pumpAndSettle();

      expect(find.text('Cuenta'), findsOneWidget);
      expect(prefs.getString(pendingQuizCodeKey), 'ABC234');
    });
  });

  testWidgets('signed in, the join page fills in the name and the code', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(initialLocation: quizJoinRoute('abc234'), routes: [
      GoRoute(
        path: JoinQuizPage.route,
        builder: (context, state) => JoinQuizPage(initialCode: state.uri.queryParameters['codigo'] ?? ''),
      ),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(_FakeAuth(
          const AppUser(id: 'u', email: 'ana@example.com', displayName: 'Ana Pérez'),
        )),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();

    expect(find.text('ABC234'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Entrar a la partida'), findsOneWidget);
  });
}
