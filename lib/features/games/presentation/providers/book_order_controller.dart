import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/domain/bible_books.dart';
import '../../domain/entities/answer_review.dart';
import '../../domain/entities/game_mode.dart';
import 'game_providers.dart';

const bookOrderSetsPerRound = 6;
const bookOrderBooksPerSet = 5;
const bookOrderLives = 3;

const _pointsPerSet = 200;
const _pointsLostPerMistake = 50;
const _minimumPointsPerSet = 50;

/// How long a wrong pick stays highlighted before the board goes back to
/// normal.
const _wrongFlashMilliseconds = 500;

class BookOrderState {
  const BookOrderState({
    required this.sets,
    required this.shuffled,
    required this.setIndex,
    required this.placed,
    required this.lives,
    required this.score,
    required this.mistakesInSet,
    required this.reviews,
    this.wrongPick,
    this.finished = false,
  });

  /// Each set in canonical order — the answer key.
  final List<List<String>> sets;

  /// The same books in the order they are drawn on screen.
  final List<List<String>> shuffled;

  final int setIndex;

  /// How many books of the current set are already placed correctly.
  final int placed;

  final int lives;
  final int score;
  final int mistakesInSet;
  final List<AnswerReview> reviews;

  /// The book the player just got wrong, highlighted briefly.
  final String? wrongPick;

  final bool finished;

  List<String> get currentSet => sets[setIndex];

  List<String> get currentBoard => shuffled[setIndex];

  /// The books already locked in, in the order they were placed.
  List<String> get placedBooks => currentSet.take(placed).toList();

  bool isPlaced(String book) => placedBooks.contains(book);

  int get completedSets => reviews.where((review) => review.isCorrect).length;

  GameSummary get summary => GameSummary(
        score: score,
        correct: completedSets,
        answered: reviews.length,
        total: sets.length,
        reviews: reviews,
      );

  BookOrderState copyWith({
    int? setIndex,
    int? placed,
    int? lives,
    int? score,
    int? mistakesInSet,
    List<AnswerReview>? reviews,
    String? wrongPick,
    bool clearWrongPick = false,
    bool? finished,
  }) {
    return BookOrderState(
      sets: sets,
      shuffled: shuffled,
      setIndex: setIndex ?? this.setIndex,
      placed: placed ?? this.placed,
      lives: lives ?? this.lives,
      score: score ?? this.score,
      mistakesInSet: mistakesInSet ?? this.mistakesInSet,
      reviews: reviews ?? this.reviews,
      wrongPick: clearWrongPick ? null : (wrongPick ?? this.wrongPick),
      finished: finished ?? this.finished,
    );
  }
}

final bookOrderControllerProvider =
    NotifierProvider.autoDispose<BookOrderController, BookOrderState>(BookOrderController.new);

/// Ordena los libros: the only game whose content is derived rather than
/// authored — the canon in [bibleBooks] is already the answer key, so the
/// rounds cost nothing to add and can never drift from the Bible the app
/// ships.
class BookOrderController extends AutoDisposeNotifier<BookOrderState> {
  Timer? _flash;

  @override
  BookOrderState build() {
    ref.onDispose(() => _flash?.cancel());

    final random = Random();
    final starts = <int>{};
    final lastStart = bibleBooks.length - bookOrderBooksPerSet;
    while (starts.length < bookOrderSetsPerRound) {
      starts.add(random.nextInt(lastStart + 1));
    }

    final sets = [
      for (final start in starts) bibleBooks.sublist(start, start + bookOrderBooksPerSet),
    ];

    return BookOrderState(
      sets: sets,
      shuffled: [for (final set in sets) set.toList()..shuffle(random)],
      setIndex: 0,
      placed: 0,
      lives: bookOrderLives,
      score: 0,
      mistakesInSet: 0,
      reviews: const [],
    );
  }

  void pick(String book) {
    final current = state;
    if (current.finished || current.isPlaced(book)) return;

    if (book == current.currentSet[current.placed]) {
      _placeCorrect(current);
    } else {
      _placeWrong(current, book);
    }
  }

  void _placeCorrect(BookOrderState current) {
    final placed = current.placed + 1;
    if (placed < bookOrderBooksPerSet) {
      state = current.copyWith(placed: placed, clearWrongPick: true);
      return;
    }

    final earned = max<int>(
      _minimumPointsPerSet,
      _pointsPerSet - current.mistakesInSet * _pointsLostPerMistake,
    );
    final completed = current.copyWith(
      score: current.score + earned,
      reviews: [...current.reviews, _reviewFor(current, isCorrect: true)],
      clearWrongPick: true,
    );

    if (completed.setIndex + 1 >= completed.sets.length) {
      _finish(completed);
      return;
    }

    state = completed.copyWith(
      setIndex: completed.setIndex + 1,
      placed: 0,
      mistakesInSet: 0,
    );
  }

  void _placeWrong(BookOrderState current, String book) {
    final lives = current.lives - 1;
    final next = current.copyWith(
      lives: lives,
      mistakesInSet: current.mistakesInSet + 1,
      wrongPick: book,
    );

    if (lives <= 0) {
      // The set in progress goes into the summary too, so the player sees the
      // order they were reaching for.
      _finish(next.copyWith(reviews: [...next.reviews, _reviewFor(next, isCorrect: false)]));
      return;
    }

    state = next;
    _flash?.cancel();
    _flash = Timer(const Duration(milliseconds: _wrongFlashMilliseconds), () {
      final latest = state;
      if (latest.finished) return;
      state = latest.copyWith(clearWrongPick: true);
    });
  }

  AnswerReview _reviewFor(BookOrderState current, {required bool isCorrect}) {
    final set = current.currentSet;
    return AnswerReview(
      prompt: 'Ordena: ${current.currentBoard.join(' · ')}',
      correctAnswer: set.join(' → '),
      givenAnswer: isCorrect ? set.join(' → ') : current.placedBooks.join(' → '),
      isCorrect: isCorrect,
      explanation: '${set.first} es el libro ${bibleBooks.indexOf(set.first) + 1} de la Biblia, '
          'y ${set.last} el ${bibleBooks.indexOf(set.last) + 1}.',
      // Links the set to the first of its books, so the summary can open it.
      reference: '${set.first} 1:1',
    );
  }

  void _finish(BookOrderState current) {
    _flash?.cancel();
    final finished = current.copyWith(finished: true, clearWrongPick: true);
    state = finished;
    ref.read(gameProfileProvider.notifier).recordRound(GameMode.bookOrder, finished.summary);
  }

  void restart() => ref.invalidateSelf();
}
