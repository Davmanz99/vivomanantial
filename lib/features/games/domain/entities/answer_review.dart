/// What happened on a single question, kept so the end-of-round summary can
/// show the player *why* each answer was what it was.
///
/// This is the piece that turns a game into study material: every review
/// carries the explanation and, where there is one, the verse it comes from,
/// which the summary renders as a link into the app's own Bible.
class AnswerReview {
  const AnswerReview({
    required this.prompt,
    required this.correctAnswer,
    required this.isCorrect,
    this.givenAnswer,
    this.explanation,
    this.reference,
  });

  /// The question, statement or clue as it was shown.
  final String prompt;

  final String correctAnswer;

  /// What the player answered. `null` when the round ran out of time or the
  /// question was skipped.
  final String? givenAnswer;

  final bool isCorrect;
  final String? explanation;

  /// A citation such as "Juan 3:16", or `null` for the few questions that
  /// aren't anchored to a single verse.
  final String? reference;

  bool get wasSkipped => givenAnswer == null;
}

/// The outcome of a finished round, shared by every game so the summary
/// screen and the stats only have to understand one shape.
class GameSummary {
  const GameSummary({
    required this.score,
    required this.correct,
    required this.answered,
    required this.total,
    required this.reviews,
  });

  final int score;
  final int correct;

  /// How many questions the player actually answered — smaller than [total]
  /// when the clock ran out or clues were passed.
  final int answered;

  final int total;
  final List<AnswerReview> reviews;

  double get accuracy => answered == 0 ? 0 : correct / answered;

  /// Experience earned. Ties progression to how well the round went rather
  /// than to how long it lasted, so grinding an easy mode isn't the fastest
  /// way to level up.
  int get xp => score ~/ 10 + correct * 5;
}
