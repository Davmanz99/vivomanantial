import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/domain/bible_reference_parser.dart';
import '../../domain/entities/answer_review.dart';
import '../../domain/entities/game_mode.dart';
import '../../domain/entities/quiz_question.dart';
import 'game_providers.dart';

const triviaQuestionsPerRound = 10;
const triviaSecondsPerQuestion = 20;

/// Points added per second left on the clock, so answering quickly is worth
/// something without making a slow correct answer worthless.
const _pointsPerSecondLeft = 5;

/// Bonus per consecutive correct answer, capped so a long streak can't
/// outweigh actually knowing the later questions.
const _streakBonus = 20;
const _maxStreakBonus = 100;

/// What a round is made of: an optional theme, an optional difficulty, and
/// whether it is the once-a-day challenge.
class TriviaConfig {
  const TriviaConfig({this.category, this.difficulty, this.daily = false, this.seed});

  /// The daily challenge: every category, every difficulty, same ten
  /// questions for the whole day.
  const TriviaConfig.daily(int seed) : this(daily: true, seed: seed);

  final QuizCategory? category;
  final QuizDifficulty? difficulty;
  final bool daily;

  /// Fixes the question draw. Only set for the daily challenge, where the
  /// round must survive leaving the screen and coming back.
  final int? seed;

  String get title => daily ? 'Reto del día' : (category?.label ?? 'Mezcla bíblica');

  @override
  bool operator ==(Object other) =>
      other is TriviaConfig &&
      other.category == category &&
      other.difficulty == difficulty &&
      other.daily == daily &&
      other.seed == seed;

  @override
  int get hashCode => Object.hash(category, difficulty, daily, seed);
}

class TriviaState {
  const TriviaState({
    required this.questions,
    required this.optionsPerQuestion,
    required this.index,
    required this.score,
    required this.streak,
    required this.bestStreak,
    required this.secondsLeft,
    required this.reviews,
    this.selected,
    this.revealed = false,
    this.hiddenOptions = const {},
    this.hintShown = false,
    this.fiftyUsed = false,
    this.hintUsed = false,
    this.skipUsed = false,
    this.lastGain = 0,
    this.finished = false,
  });

  final List<QuizQuestion> questions;

  /// The options of each question, shuffled once when the round is built —
  /// not on every rebuild, which would make them jump around as the widget
  /// redraws, and not left in file order, which would put the right answer
  /// first every time.
  final List<List<String>> optionsPerQuestion;

  final int index;
  final int score;
  final int streak;
  final int bestStreak;
  final int secondsLeft;
  final List<AnswerReview> reviews;

  /// The option the player tapped, or `null` when the clock ran out.
  final String? selected;

  /// Whether the answer is on screen. Separate from [selected] because a
  /// timeout reveals the answer without a selection.
  final bool revealed;

  /// Options removed by the 50/50 lifeline, for the current question only.
  final Set<String> hiddenOptions;

  final bool hintShown;
  final bool fiftyUsed;
  final bool hintUsed;
  final bool skipUsed;

  /// Points won on the question just answered, shown as a "+150" flourish.
  final int lastGain;

  final bool finished;

  QuizQuestion get currentQuestion => questions[index];

  List<String> get currentOptions => optionsPerQuestion[index];

  int get correctCount => reviews.where((review) => review.isCorrect).length;

  GameSummary get summary => GameSummary(
        score: score,
        correct: correctCount,
        answered: reviews.where((review) => !review.wasSkipped).length,
        total: questions.length,
        reviews: reviews,
      );

  /// The state of the next question, with everything per-question reset.
  TriviaState advanced() {
    return TriviaState(
      questions: questions,
      optionsPerQuestion: optionsPerQuestion,
      index: index + 1,
      score: score,
      streak: streak,
      bestStreak: bestStreak,
      secondsLeft: triviaSecondsPerQuestion,
      reviews: reviews,
      fiftyUsed: fiftyUsed,
      hintUsed: hintUsed,
      skipUsed: skipUsed,
    );
  }

  TriviaState copyWith({
    int? score,
    int? streak,
    int? bestStreak,
    int? secondsLeft,
    List<AnswerReview>? reviews,
    String? selected,
    bool? revealed,
    Set<String>? hiddenOptions,
    bool? hintShown,
    bool? fiftyUsed,
    bool? hintUsed,
    bool? skipUsed,
    int? lastGain,
    bool? finished,
  }) {
    return TriviaState(
      questions: questions,
      optionsPerQuestion: optionsPerQuestion,
      index: index,
      score: score ?? this.score,
      streak: streak ?? this.streak,
      bestStreak: bestStreak ?? this.bestStreak,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      reviews: reviews ?? this.reviews,
      selected: selected ?? this.selected,
      revealed: revealed ?? this.revealed,
      hiddenOptions: hiddenOptions ?? this.hiddenOptions,
      hintShown: hintShown ?? this.hintShown,
      fiftyUsed: fiftyUsed ?? this.fiftyUsed,
      hintUsed: hintUsed ?? this.hintUsed,
      skipUsed: skipUsed ?? this.skipUsed,
      lastGain: lastGain ?? this.lastGain,
      finished: finished ?? this.finished,
    );
  }
}

final triviaControllerProvider = AsyncNotifierProvider.autoDispose
    .family<TriviaController, TriviaState, TriviaConfig>(TriviaController.new);

/// Runs a trivia round: draws the questions, owns the per-question clock,
/// scores the answers and hands the finished round to the profile.
class TriviaController extends AutoDisposeFamilyAsyncNotifier<TriviaState, TriviaConfig> {
  Timer? _timer;
  bool _disposed = false;

  @override
  Future<TriviaState> build(TriviaConfig arg) async {
    _timer?.cancel();
    // "Jugar otra vez" rebuilds through `invalidateSelf`, and Riverpod reuses
    // this same instance for that rebuild — so the guard set by the previous
    // life's `onDispose` has to be lifted here. Leaving it set makes the new
    // round refuse every state change: clock stuck, taps ignored.
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
    });

    final all = await ref.watch(quizQuestionsProvider.future);
    final random = arg.seed == null ? Random() : Random(arg.seed);
    final questions = _draw(all, arg, random);
    final options = [
      for (final question in questions) question.options.toList()..shuffle(random),
    ];

    _startTimer();
    return TriviaState(
      questions: questions,
      optionsPerQuestion: options,
      index: 0,
      score: 0,
      streak: 0,
      bestStreak: 0,
      secondsLeft: triviaSecondsPerQuestion,
      reviews: const [],
    );
  }

  /// Picks the round's questions, widening the filter rather than returning a
  /// short round: a category with fewer than ten questions at the chosen
  /// difficulty falls back to that category at any difficulty, and then to
  /// the whole bank.
  List<QuizQuestion> _draw(List<QuizQuestion> all, TriviaConfig config, Random random) {
    bool matchesCategory(QuizQuestion q) =>
        config.category == null || q.category == config.category;
    bool matchesDifficulty(QuizQuestion q) =>
        config.difficulty == null || q.difficulty == config.difficulty;

    var pool = all.where((q) => matchesCategory(q) && matchesDifficulty(q)).toList();
    if (pool.length < triviaQuestionsPerRound) {
      pool = all.where(matchesCategory).toList();
    }
    if (pool.length < triviaQuestionsPerRound) {
      pool = [...all];
    }

    pool.shuffle(random);
    return pool.take(triviaQuestionsPerRound).toList();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final current = state.valueOrNull;
    if (current == null || current.revealed || current.finished) return;

    if (current.secondsLeft <= 1) {
      _timer?.cancel();
      _reveal(current, selected: null, isCorrect: false, gained: 0, secondsLeft: 0);
    } else {
      _set(current.copyWith(secondsLeft: current.secondsLeft - 1));
    }
  }

  void answer(String option) {
    final current = state.valueOrNull;
    if (current == null || current.revealed || current.finished) return;
    _timer?.cancel();

    final question = current.currentQuestion;
    final isCorrect = option == question.answer;
    final gained = isCorrect
        ? question.difficulty.points +
            current.secondsLeft * _pointsPerSecondLeft +
            min<int>(current.streak * _streakBonus, _maxStreakBonus)
        : 0;

    _reveal(current, selected: option, isCorrect: isCorrect, gained: gained);
  }

  void _reveal(
    TriviaState current, {
    required String? selected,
    required bool isCorrect,
    required int gained,
    int? secondsLeft,
  }) {
    final question = current.currentQuestion;
    final streak = isCorrect ? current.streak + 1 : 0;

    _set(current.copyWith(
      revealed: true,
      selected: selected,
      secondsLeft: secondsLeft ?? current.secondsLeft,
      score: current.score + gained,
      lastGain: gained,
      streak: streak,
      bestStreak: max<int>(current.bestStreak, streak),
      reviews: [
        ...current.reviews,
        AnswerReview(
          prompt: question.question,
          correctAnswer: question.answer,
          givenAnswer: selected,
          isCorrect: isCorrect,
          explanation: question.explanation,
          reference: question.reference,
        ),
      ],
    ));
  }

  /// Removes two wrong options. Free of charge but usable once per round.
  void useFiftyFifty() {
    final current = state.valueOrNull;
    if (current == null || current.fiftyUsed || current.revealed || current.finished) return;

    final wrong = current.currentOptions
        .where((option) => option != current.currentQuestion.answer)
        .toList()
      ..shuffle();

    _set(current.copyWith(
      fiftyUsed: true,
      hiddenOptions: wrong.take(2).toSet(),
    ));
  }

  /// Reveals where the answer comes from — the book, when the question has a
  /// reference. A hint that teaches rather than one that just narrows.
  void useHint() {
    final current = state.valueOrNull;
    if (current == null || current.hintUsed || current.revealed || current.finished) return;
    _set(current.copyWith(hintUsed: true, hintShown: true));
  }

  /// Passes on the question without scoring it. Recorded as skipped so the
  /// summary still shows the answer and its verse.
  void skip() {
    final current = state.valueOrNull;
    if (current == null || current.skipUsed || current.revealed || current.finished) return;
    _timer?.cancel();

    final question = current.currentQuestion;
    final withReview = current.copyWith(
      skipUsed: true,
      streak: 0,
      reviews: [
        ...current.reviews,
        AnswerReview(
          prompt: question.question,
          correctAnswer: question.answer,
          isCorrect: false,
          explanation: question.explanation,
          reference: question.reference,
        ),
      ],
    );

    _advanceFrom(withReview);
  }

  void next() {
    final current = state.valueOrNull;
    if (current == null || !current.revealed || current.finished) return;
    _advanceFrom(current);
  }

  void _advanceFrom(TriviaState current) {
    if (current.index + 1 >= current.questions.length) {
      _finish(current);
      return;
    }
    _set(current.advanced());
    _startTimer();
  }

  void _finish(TriviaState current) {
    _timer?.cancel();
    final finished = current.copyWith(finished: true, revealed: true);
    _set(finished);
    if (_disposed) return;
    ref.read(gameProfileProvider.notifier).recordRound(
          GameMode.trivia,
          finished.summary,
          daily: arg.daily,
        );
  }

  void restart() {
    ref.invalidateSelf();
  }

  void _set(TriviaState next) {
    if (_disposed) return;
    state = AsyncData(next);
  }
}

/// The text shown when the player spends the hint lifeline.
String triviaHint(QuizQuestion question) {
  final reference = question.reference;
  if (reference == null) {
    return 'Fíjate bien: la respuesta correcta empieza por "${question.answer[0]}".';
  }

  final parsed = parseVerseCitation(reference);
  if (parsed == null) {
    return 'La respuesta está en $reference.';
  }
  return 'La respuesta está en ${parsed.book}, capítulo ${parsed.chapter}.';
}
