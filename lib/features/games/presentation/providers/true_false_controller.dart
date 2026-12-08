import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/answer_review.dart';
import '../../domain/entities/game_mode.dart';
import '../../domain/entities/true_false_statement.dart';
import 'game_providers.dart';

const trueFalseRoundSeconds = 60;

/// How long the verdict stays on screen before the next statement. Short
/// enough to keep the round frantic, long enough to read the explanation's
/// first line — the full text is always available in the summary.
const _revealMilliseconds = 1100;

const _pointsPerCorrect = 100;
const _streakBonus = 15;
const _maxStreakBonus = 90;

/// Seconds taken off the clock for a wrong answer. The cost is time rather
/// than points, so a guess is never free but also never ends the round.
const _wrongAnswerPenaltySeconds = 3;

class TrueFalseState {
  const TrueFalseState({
    required this.statements,
    required this.index,
    required this.score,
    required this.streak,
    required this.secondsLeft,
    required this.reviews,
    this.answeredTrue,
    this.revealed = false,
    this.lastCorrect = false,
    this.finished = false,
  });

  final List<TrueFalseStatement> statements;
  final int index;
  final int score;
  final int streak;
  final int secondsLeft;
  final List<AnswerReview> reviews;

  /// What the player just chose, or `null` before answering.
  final bool? answeredTrue;

  final bool revealed;
  final bool lastCorrect;
  final bool finished;

  TrueFalseStatement get current => statements[index];

  int get correctCount => reviews.where((review) => review.isCorrect).length;

  GameSummary get summary => GameSummary(
        score: score,
        correct: correctCount,
        answered: reviews.length,
        total: reviews.length,
        reviews: reviews,
      );

  TrueFalseState copyWith({
    int? index,
    int? score,
    int? streak,
    int? secondsLeft,
    List<AnswerReview>? reviews,
    bool? answeredTrue,
    bool? revealed,
    bool? lastCorrect,
    bool? finished,
    bool clearAnswer = false,
  }) {
    return TrueFalseState(
      statements: statements,
      index: index ?? this.index,
      score: score ?? this.score,
      streak: streak ?? this.streak,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      reviews: reviews ?? this.reviews,
      answeredTrue: clearAnswer ? null : (answeredTrue ?? this.answeredTrue),
      revealed: revealed ?? this.revealed,
      lastCorrect: lastCorrect ?? this.lastCorrect,
      finished: finished ?? this.finished,
    );
  }
}

final trueFalseControllerProvider =
    AsyncNotifierProvider.autoDispose<TrueFalseController, TrueFalseState>(
  TrueFalseController.new,
);

/// A sixty-second run through as many statements as the player can judge.
class TrueFalseController extends AutoDisposeAsyncNotifier<TrueFalseState> {
  Timer? _clock;
  Timer? _reveal;
  bool _disposed = false;

  @override
  Future<TrueFalseState> build() async {
    _clock?.cancel();
    _reveal?.cancel();
    // Lifted on every rebuild: `invalidateSelf` reuses this instance, so a
    // guard left over from the previous round would freeze the new one.
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _clock?.cancel();
      _reveal?.cancel();
    });

    final all = await ref.watch(trueFalseStatementsProvider.future);
    final statements = [...all]..shuffle(Random());

    _startClock();
    return TrueFalseState(
      statements: statements,
      index: 0,
      score: 0,
      streak: 0,
      secondsLeft: trueFalseRoundSeconds,
      reviews: const [],
    );
  }

  void _startClock() {
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final current = state.valueOrNull;
    if (current == null || current.finished) return;

    if (current.secondsLeft <= 1) {
      _finish(current.copyWith(secondsLeft: 0));
    } else {
      _set(current.copyWith(secondsLeft: current.secondsLeft - 1));
    }
  }

  void answer(bool saidTrue) {
    final current = state.valueOrNull;
    if (current == null || current.revealed || current.finished) return;

    final statement = current.current;
    final isCorrect = saidTrue == statement.isTrue;
    final streak = isCorrect ? current.streak + 1 : 0;
    final gained = isCorrect
        ? _pointsPerCorrect + min<int>(current.streak * _streakBonus, _maxStreakBonus)
        : 0;
    final secondsLeft = isCorrect
        ? current.secondsLeft
        : max<int>(0, current.secondsLeft - _wrongAnswerPenaltySeconds);

    final revealed = current.copyWith(
      revealed: true,
      answeredTrue: saidTrue,
      lastCorrect: isCorrect,
      score: current.score + gained,
      streak: streak,
      secondsLeft: secondsLeft,
      reviews: [
        ...current.reviews,
        AnswerReview(
          prompt: statement.statement,
          correctAnswer: statement.isTrue ? 'Verdadero' : 'Falso',
          givenAnswer: saidTrue ? 'Verdadero' : 'Falso',
          isCorrect: isCorrect,
          explanation: statement.explanation,
          reference: statement.reference,
        ),
      ],
    );
    _set(revealed);

    if (secondsLeft == 0) {
      _finish(revealed);
      return;
    }

    _reveal?.cancel();
    _reveal = Timer(const Duration(milliseconds: _revealMilliseconds), _advance);
  }

  void _advance() {
    final current = state.valueOrNull;
    if (current == null || current.finished) return;

    // The bank is finite; wrapping keeps a fast player going instead of
    // ending the round early with time still on the clock.
    final nextIndex = (current.index + 1) % current.statements.length;
    _set(current.copyWith(
      index: nextIndex,
      revealed: false,
      clearAnswer: true,
    ));
  }

  void _finish(TrueFalseState current) {
    _clock?.cancel();
    _reveal?.cancel();
    final finished = current.copyWith(finished: true);
    _set(finished);
    if (_disposed) return;
    ref.read(gameProfileProvider.notifier).recordRound(GameMode.trueFalse, finished.summary);
  }

  void restart() => ref.invalidateSelf();

  void _set(TrueFalseState next) {
    if (_disposed) return;
    state = AsyncData(next);
  }
}
