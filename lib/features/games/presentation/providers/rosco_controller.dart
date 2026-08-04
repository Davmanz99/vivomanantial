import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/text_normalizer.dart';
import '../../domain/entities/answer_review.dart';
import '../../domain/entities/game_mode.dart';
import '../../domain/entities/rosco_round.dart';
import 'game_providers.dart';

const roscoRoundSeconds = 180;

const _pointsPerCorrect = 200;

/// Points per second left when the whole ring is resolved, so finishing early
/// beats finishing at all.
const _pointsPerSecondLeft = 5;

/// Where a letter stands. `passed` letters come back around on the next lap,
/// exactly as in the television game.
enum RoscoLetterStatus { pending, passed, correct, wrong }

final RegExp _nonLetters = RegExp(r'[^a-zñ0-9]');

/// Articles a player might type in front of the answer ("la vid"). Accepted
/// so the round isn't lost to a grammatical reflex.
const _articles = ['el', 'la', 'los', 'las', 'un', 'una'];

String _normalizeAnswer(String value) =>
    removeDiacritics(value).toLowerCase().replaceAll(_nonLetters, '');

/// Whether [given] counts as [expected]: accents, capitals, spaces and a
/// leading article are all forgiven; the word itself is not.
bool roscoMatches(String given, String expected) {
  final normalizedGiven = _normalizeAnswer(given);
  final normalizedExpected = _normalizeAnswer(expected);
  if (normalizedGiven.isEmpty || normalizedExpected.isEmpty) return false;
  if (normalizedGiven == normalizedExpected) return true;
  return _articles.any((article) => normalizedGiven == '$article$normalizedExpected');
}

class RoscoState {
  const RoscoState({
    required this.round,
    required this.statuses,
    required this.given,
    required this.index,
    required this.score,
    required this.secondsLeft,
    this.finished = false,
    this.lastWasCorrect,
  });

  final RoscoRound round;
  final List<RoscoLetterStatus> statuses;

  /// What the player typed for each letter, aligned with [statuses].
  final List<String?> given;

  final int index;
  final int score;
  final int secondsLeft;
  final bool finished;

  /// Drives the flash of colour after answering. `null` before the first
  /// answer of a lap.
  final bool? lastWasCorrect;

  RoscoItem get current => round.items[index];

  int get correctCount =>
      statuses.where((status) => status == RoscoLetterStatus.correct).length;

  int get wrongCount => statuses.where((status) => status == RoscoLetterStatus.wrong).length;

  int get remaining => statuses
      .where((status) => status == RoscoLetterStatus.pending || status == RoscoLetterStatus.passed)
      .length;

  GameSummary get summary {
    final reviews = <AnswerReview>[];
    for (var i = 0; i < round.items.length; i++) {
      final item = round.items[i];
      reviews.add(AnswerReview(
        prompt: item.prompt,
        correctAnswer: item.answer,
        givenAnswer: given[i],
        isCorrect: statuses[i] == RoscoLetterStatus.correct,
        explanation: item.clue,
        reference: item.reference,
      ));
    }

    return GameSummary(
      score: score,
      correct: correctCount,
      answered: statuses.where((status) => status != RoscoLetterStatus.pending).length,
      total: round.items.length,
      reviews: reviews,
    );
  }

  RoscoState copyWith({
    List<RoscoLetterStatus>? statuses,
    List<String?>? given,
    int? index,
    int? score,
    int? secondsLeft,
    bool? finished,
    bool? lastWasCorrect,
  }) {
    return RoscoState(
      round: round,
      statuses: statuses ?? this.statuses,
      given: given ?? this.given,
      index: index ?? this.index,
      score: score ?? this.score,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      finished: finished ?? this.finished,
      lastWasCorrect: lastWasCorrect ?? this.lastWasCorrect,
    );
  }
}

final roscoControllerProvider =
    AsyncNotifierProvider.autoDispose<RoscoController, RoscoState>(RoscoController.new);

/// Runs one ring: three minutes, one clue per letter, and the option to pass
/// and come back to what you skipped.
class RoscoController extends AutoDisposeAsyncNotifier<RoscoState> {
  Timer? _timer;
  bool _disposed = false;

  @override
  Future<RoscoState> build() async {
    _timer?.cancel();
    // Lifted on every rebuild: `invalidateSelf` reuses this instance, so a
    // guard left over from the previous round would freeze the new one.
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
    });

    final rounds = await ref.watch(roscoRoundsProvider.future);
    final round = rounds[Random().nextInt(rounds.length)];

    _startTimer();
    return RoscoState(
      round: round,
      statuses: List.filled(round.items.length, RoscoLetterStatus.pending),
      given: List.filled(round.items.length, null),
      index: 0,
      score: 0,
      secondsLeft: roscoRoundSeconds,
    );
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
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

  void answer(String text) {
    final current = state.valueOrNull;
    if (current == null || current.finished || text.trim().isEmpty) return;

    final isCorrect = roscoMatches(text, current.current.answer);
    final statuses = [...current.statuses];
    statuses[current.index] = isCorrect ? RoscoLetterStatus.correct : RoscoLetterStatus.wrong;

    final given = [...current.given];
    given[current.index] = text.trim();

    _moveOn(current.copyWith(
      statuses: statuses,
      given: given,
      score: current.score + (isCorrect ? _pointsPerCorrect : 0),
      lastWasCorrect: isCorrect,
    ));
  }

  /// "Pasapalabra": leaves the letter for the next lap.
  void pass() {
    final current = state.valueOrNull;
    if (current == null || current.finished) return;

    final statuses = [...current.statuses];
    if (statuses[current.index] == RoscoLetterStatus.pending) {
      statuses[current.index] = RoscoLetterStatus.passed;
    }

    _moveOn(current.copyWith(statuses: statuses));
  }

  /// Advances to the next unresolved letter, wrapping around the ring. Ends
  /// the round when nothing is left.
  void _moveOn(RoscoState current) {
    final total = current.statuses.length;
    for (var step = 1; step <= total; step++) {
      final candidate = (current.index + step) % total;
      final status = current.statuses[candidate];
      if (status == RoscoLetterStatus.pending || status == RoscoLetterStatus.passed) {
        _set(current.copyWith(index: candidate));
        return;
      }
    }

    _finish(current);
  }

  void _finish(RoscoState current) {
    _timer?.cancel();
    // The clock bonus is only paid for a ring that was actually completed.
    final bonus = current.remaining == 0 ? current.secondsLeft * _pointsPerSecondLeft : 0;
    final finished = current.copyWith(finished: true, score: current.score + bonus);
    _set(finished);
    if (_disposed) return;
    ref.read(gameProfileProvider.notifier).recordRound(GameMode.rosco, finished.summary);
  }

  void restart() => ref.invalidateSelf();

  void _set(RoscoState next) {
    if (_disposed) return;
    state = AsyncData(next);
  }
}
