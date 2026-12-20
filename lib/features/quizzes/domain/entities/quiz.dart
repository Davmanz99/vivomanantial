/// Whether a quiz is still being written or can be played.
enum QuizStatus {
  draft('draft', 'Borrador'),
  ready('ready', 'Listo');

  const QuizStatus(this.id, this.label);

  /// As stored in the `quizzes.status` column.
  final String id;
  final String label;

  static QuizStatus byId(String? id) => id == ready.id ? ready : draft;
}

enum QuizItemKind {
  multiple('multiple', 'Opción múltiple'),
  trueFalse('true_false', 'Verdadero o falso');

  const QuizItemKind(this.id, this.label);

  /// As stored in the `quiz_questions.kind` column.
  final String id;
  final String label;

  static QuizItemKind byId(String? id) => id == trueFalse.id ? trueFalse : multiple;
}

/// The two answers of a true-or-false question, always in this order.
const trueFalseOptions = ['Verdadero', 'Falso'];

const minOptions = 2;
const maxOptions = 4;

/// The seconds a question can be given, offered as a short list rather than
/// a free number so nobody has to type one.
const secondsChoices = [10, 20, 30, 45, 60];
const defaultSecondsPerQuestion = 20;

/// One question of a user-made quiz.
///
/// Named apart from the built-in trivia's `QuizQuestion`, which comes from
/// the app's own question bank and carries categories and explanations.
class QuizItem {
  const QuizItem({
    required this.kind,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    this.reference,
    this.image,
  });

  /// A fresh multiple-choice question with two empty answers, the first
  /// marked correct so there is always one.
  const QuizItem.empty()
      : kind = QuizItemKind.multiple,
        prompt = '',
        options = const ['', ''],
        correctIndex = 0,
        reference = null,
        image = null;

  final QuizItemKind kind;
  final String prompt;
  final List<String> options;
  final int correctIndex;

  /// The Bible passage the answer comes from, as written ("Juan 3:16").
  final String? reference;

  /// The https address of a picture shown with the question.
  final String? image;

  QuizItem copyWith({
    QuizItemKind? kind,
    String? prompt,
    List<String>? options,
    int? correctIndex,
    String? reference,
    String? image,
  }) {
    return QuizItem(
      kind: kind ?? this.kind,
      prompt: prompt ?? this.prompt,
      options: options ?? this.options,
      correctIndex: correctIndex ?? this.correctIndex,
      reference: reference ?? this.reference,
      image: image ?? this.image,
    );
  }

  /// Switches between the two kinds, keeping whatever still makes sense:
  /// a true-or-false question always has the same two answers, and going
  /// back to multiple choice starts from them rather than from nothing.
  QuizItem withKind(QuizItemKind kind) {
    if (kind == this.kind) return this;
    return QuizItem(
      kind: kind,
      prompt: prompt,
      options: kind == QuizItemKind.trueFalse ? trueFalseOptions : List.of(options),
      correctIndex: correctIndex.clamp(0, 1),
      reference: reference,
      image: image,
    );
  }

  Map<String, dynamic> toJson() => {
        'kind': kind.id,
        'prompt': prompt.trim(),
        'options': [for (final option in options) option.trim()],
        'correct_index': correctIndex,
        'reference': reference?.trim() ?? '',
        'image': image?.trim() ?? '',
      };

  static QuizItem fromRow(Map<String, dynamic> row) {
    final reference = row['reference'] as String?;
    return QuizItem(
      kind: QuizItemKind.byId(row['kind'] as String?),
      prompt: row['prompt'] as String? ?? '',
      options: [for (final option in row['options'] as List? ?? const []) '$option'],
      correctIndex: (row['correct_index'] as num?)?.toInt() ?? 0,
      reference: reference == null || reference.isEmpty ? null : reference,
      image: row['image'] as String?,
    );
  }
}

/// A quiz someone wrote, to be played live with a QR code.
class Quiz {
  const Quiz({
    this.id,
    this.ownerId,
    this.title = '',
    this.description = '',
    this.church = '',
    this.secondsPerQuestion = defaultSecondsPerQuestion,
    this.status = QuizStatus.draft,
    this.hidden = false,
    this.questions = const [],
    this.questionCount,
    this.updatedAt,
  });

  /// Null until it is first saved.
  final String? id;
  final String? ownerId;
  final String title;
  final String description;

  /// The creator's church, copied in when the quiz is saved.
  final String church;
  final int secondsPerQuestion;
  final QuizStatus status;

  /// Set only by an administrator, for content that shouldn't be played.
  final bool hidden;

  /// Empty in lists, which only load the count (see [questionCount]).
  final List<QuizItem> questions;

  /// How many questions it has, when [questions] weren't loaded.
  final int? questionCount;
  final DateTime? updatedAt;

  int get size => questionCount ?? questions.length;

  Quiz copyWith({
    String? id,
    String? title,
    String? description,
    String? church,
    int? secondsPerQuestion,
    QuizStatus? status,
    List<QuizItem>? questions,
  }) {
    return Quiz(
      id: id ?? this.id,
      ownerId: ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      church: church ?? this.church,
      secondsPerQuestion: secondsPerQuestion ?? this.secondsPerQuestion,
      status: status ?? this.status,
      hidden: hidden,
      questions: questions ?? this.questions,
      questionCount: questions != null ? null : questionCount,
      updatedAt: updatedAt,
    );
  }

  static Quiz fromRow(Map<String, dynamic> row) {
    final rawQuestions = row['quiz_questions'];
    final questions = <QuizItem>[];
    int? count;
    if (rawQuestions is List) {
      final full = rawQuestions.isNotEmpty &&
          rawQuestions.first is Map &&
          (rawQuestions.first as Map).containsKey('prompt');
      if (full) {
        final rows = [for (final q in rawQuestions) Map<String, dynamic>.from(q as Map)]
          ..sort((a, b) => (a['position'] as num).compareTo(b['position'] as num));
        questions.addAll(rows.map(QuizItem.fromRow));
      } else {
        count = rawQuestions.length;
      }
    }
    return Quiz(
      id: row['id'] as String?,
      ownerId: row['owner_id'] as String?,
      title: row['title'] as String? ?? '',
      description: row['description'] as String? ?? '',
      church: row['church'] as String? ?? '',
      secondsPerQuestion:
          (row['seconds_per_question'] as num?)?.toInt() ?? defaultSecondsPerQuestion,
      status: QuizStatus.byId(row['status'] as String?),
      hidden: row['hidden'] as bool? ?? false,
      questions: questions,
      questionCount: count,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
    );
  }
}

/// Whether [link] can be shown as a question's picture.
bool isImageLink(String? link) {
  final uri = Uri.tryParse(link?.trim() ?? '');
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// What still stops [quiz] from being played, in plain words. Empty when it
/// is ready. A draft can be saved with any of these still open.
List<String> quizProblems(Quiz quiz) {
  final problems = <String>[];
  if (quiz.title.trim().isEmpty) problems.add('Ponle un título al quiz.');
  if (quiz.questions.isEmpty) problems.add('Agrega al menos una pregunta.');
  for (var i = 0; i < quiz.questions.length; i++) {
    final item = quiz.questions[i];
    final label = 'Pregunta ${i + 1}';
    if (item.prompt.trim().isEmpty) problems.add('$label: escribe la pregunta.');
    if (item.options.length < minOptions || item.options.length > maxOptions) {
      problems.add('$label: debe tener entre $minOptions y $maxOptions respuestas.');
    } else if (item.options.any((option) => option.trim().isEmpty)) {
      problems.add('$label: hay una respuesta en blanco.');
    }
    if (item.correctIndex < 0 || item.correctIndex >= item.options.length) {
      problems.add('$label: marca la respuesta correcta.');
    }
    final image = item.image?.trim() ?? '';
    if (image.isNotEmpty && !isImageLink(image)) {
      problems.add('$label: el enlace de la imagen debe empezar con https://');
    }
  }
  return problems;
}
