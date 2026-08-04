import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/domain/entities/bible_verse.dart';
import '../../domain/entities/answer_review.dart';
import '../../domain/entities/game_mode.dart';
import '../../domain/entities/verse_gap.dart';
import 'game_providers.dart';

const verseGapItemsPerRound = 8;
const verseGapSecondsPerItem = 25;

const _basePoints = 120;
const _pointsPerSecondLeft = 4;
const _streakBonus = 25;
const _maxStreakBonus = 100;

/// One playable item: the verse as the Bible actually words it, with the
/// missing word taken out and four candidates to put back.
class GapQuestion {
  const GapQuestion({
    required this.verse,
    required this.masked,
    required this.answer,
    required this.options,
  });

  final BibleVerse verse;

  /// The verse text with the missing word replaced by a blank.
  final String masked;

  final String answer;
  final List<String> options;

  String get reference => verse.reference;
}

class VerseGapState {
  const VerseGapState({
    required this.questions,
    required this.index,
    required this.score,
    required this.streak,
    required this.secondsLeft,
    required this.reviews,
    this.selected,
    this.revealed = false,
    this.lastGain = 0,
    this.finished = false,
  });

  final List<GapQuestion> questions;
  final int index;
  final int score;
  final int streak;
  final int secondsLeft;
  final List<AnswerReview> reviews;
  final String? selected;
  final bool revealed;
  final int lastGain;
  final bool finished;

  GapQuestion get current => questions[index];

  int get correctCount => reviews.where((review) => review.isCorrect).length;

  GameSummary get summary => GameSummary(
        score: score,
        correct: correctCount,
        answered: reviews.where((review) => !review.wasSkipped).length,
        total: questions.length,
        reviews: reviews,
      );

  VerseGapState advanced() {
    return VerseGapState(
      questions: questions,
      index: index + 1,
      score: score,
      streak: streak,
      secondsLeft: verseGapSecondsPerItem,
      reviews: reviews,
    );
  }

  VerseGapState copyWith({
    int? score,
    int? streak,
    int? secondsLeft,
    List<AnswerReview>? reviews,
    String? selected,
    bool? revealed,
    int? lastGain,
    bool? finished,
  }) {
    return VerseGapState(
      questions: questions,
      index: index,
      score: score ?? this.score,
      streak: streak ?? this.streak,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      reviews: reviews ?? this.reviews,
      selected: selected ?? this.selected,
      revealed: revealed ?? this.revealed,
      lastGain: lastGain ?? this.lastGain,
      finished: finished ?? this.finished,
    );
  }
}

final verseGapControllerProvider =
    AsyncNotifierProvider.autoDispose<VerseGapController, VerseGapState>(VerseGapController.new);

/// Builds a round out of real verses: each item's text is read from the
/// bundled Bible at play time rather than stored alongside the question, so
/// the game can only ever quote what the app's own reader would show.
class VerseGapController extends AutoDisposeAsyncNotifier<VerseGapState> {
  Timer? _timer;
  bool _disposed = false;

  @override
  Future<VerseGapState> build() async {
    _timer?.cancel();
    // Lifted on every rebuild: `invalidateSelf` reuses this instance, so a
    // guard left over from the previous round would freeze the new one.
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
    });

    final all = await ref.watch(verseGapsProvider.future);
    final random = Random();
    final pool = [...all]..shuffle(random);

    final questions = <GapQuestion>[];
    for (final gap in pool) {
      if (questions.length == verseGapItemsPerRound) break;
      final question = await _resolve(gap, random);
      if (question != null) questions.add(question);
    }

    _startTimer();
    return VerseGapState(
      questions: questions,
      index: 0,
      score: 0,
      streak: 0,
      secondsLeft: verseGapSecondsPerItem,
      reviews: const [],
    );
  }

  /// Turns a bank entry into a playable item, or `null` when the verse can't
  /// be read or the missing word isn't in it — a content slip should cost one
  /// item, not the round.
  Future<GapQuestion?> _resolve(VerseGap gap, Random random) async {
    final verse = await ref.watch(verseLookupProvider(gap.reference).future);
    if (verse == null) return null;

    final masked = maskVerse(verse.text, gap.blank);
    if (masked == null) return null;

    return GapQuestion(
      verse: verse,
      masked: masked,
      answer: gap.blank,
      options: [gap.blank, ...gap.distractors]..shuffle(random),
    );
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

    final isCorrect = option == current.current.answer;
    final gained = isCorrect
        ? _basePoints +
            current.secondsLeft * _pointsPerSecondLeft +
            min<int>(current.streak * _streakBonus, _maxStreakBonus)
        : 0;

    _reveal(current, selected: option, isCorrect: isCorrect, gained: gained);
  }

  void _reveal(
    VerseGapState current, {
    required String? selected,
    required bool isCorrect,
    required int gained,
    int? secondsLeft,
  }) {
    final question = current.current;
    _set(current.copyWith(
      revealed: true,
      selected: selected,
      secondsLeft: secondsLeft ?? current.secondsLeft,
      score: current.score + gained,
      lastGain: gained,
      streak: isCorrect ? current.streak + 1 : 0,
      reviews: [
        ...current.reviews,
        AnswerReview(
          prompt: question.masked,
          correctAnswer: question.answer,
          givenAnswer: selected,
          isCorrect: isCorrect,
          explanation: question.verse.text,
          reference: question.reference,
        ),
      ],
    ));
  }

  void next() {
    final current = state.valueOrNull;
    if (current == null || !current.revealed || current.finished) return;

    if (current.index + 1 >= current.questions.length) {
      _finish(current);
      return;
    }
    _set(current.advanced());
    _startTimer();
  }

  void _finish(VerseGapState current) {
    _timer?.cancel();
    final finished = current.copyWith(finished: true);
    _set(finished);
    if (_disposed) return;
    ref.read(gameProfileProvider.notifier).recordRound(GameMode.verseGap, finished.summary);
  }

  void restart() => ref.invalidateSelf();

  void _set(VerseGapState next) {
    if (_disposed) return;
    state = AsyncData(next);
  }
}
