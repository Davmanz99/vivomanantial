/// The themes a trivia round can be narrowed to. The [name] of each value is
/// the id used in `assets/data/game_questions.json`.
enum QuizCategory {
  personajes('Personajes'),
  relatos('Relatos'),
  jesus('Vida de Jesús'),
  doctrina('Doctrina'),
  libros('Libros y autores'),
  reyes('Profetas y reyes');

  const QuizCategory(this.label);

  final String label;

  static QuizCategory? byId(String id) {
    for (final category in QuizCategory.values) {
      if (category.name == id) return category;
    }
    return null;
  }
}

/// How hard a question is. Also drives the points a correct answer is worth,
/// so a "difícil" round is worth playing over an easy one.
enum QuizDifficulty {
  facil('Fácil', 100),
  medio('Medio', 150),
  dificil('Difícil', 200);

  const QuizDifficulty(this.label, this.points);

  final String label;

  /// Base points for a correct answer, before the time and streak bonuses.
  final int points;

  static QuizDifficulty? byId(String id) {
    for (final difficulty in QuizDifficulty.values) {
      if (difficulty.name == id) return difficulty;
    }
    return null;
  }
}

/// One multiple-choice question, together with what makes it teachable: the
/// [explanation] and the [reference] the answer comes from.
///
/// The reference is optional because a handful of questions are about the
/// Bible's own structure ("¿cuántos libros tiene?") and have no single verse
/// behind them; everything else carries one.
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.category,
    required this.difficulty,
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
    this.reference,
  });

  final String id;
  final QuizCategory category;
  final QuizDifficulty difficulty;
  final String question;
  final List<String> options;
  final String answer;
  final String explanation;
  final String? reference;

  /// Returns `null` for an entry that can't be read back — a missing field,
  /// an unknown category, or an answer that isn't among the options. A single
  /// bad record should drop out quietly rather than break the whole bank.
  static QuizQuestion? tryFromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final question = json['question'];
    final answer = json['answer'];
    final explanation = json['explanation'];
    final rawOptions = json['options'];
    if (id is! String ||
        question is! String ||
        answer is! String ||
        explanation is! String ||
        rawOptions is! List) {
      return null;
    }

    final options = rawOptions.whereType<String>().toList();
    if (options.length < 2 || !options.contains(answer)) return null;

    final category = QuizCategory.byId(json['category'] as String? ?? '');
    final difficulty = QuizDifficulty.byId(json['difficulty'] as String? ?? '');
    if (category == null || difficulty == null) return null;

    return QuizQuestion(
      id: id,
      category: category,
      difficulty: difficulty,
      question: question,
      options: List.unmodifiable(options),
      answer: answer,
      explanation: explanation,
      reference: json['reference'] as String?,
    );
  }
}
