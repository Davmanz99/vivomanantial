import 'quiz.dart';

/// Where a live game is: waiting for players, a question open, its answer
/// shown, or over.
enum LiveStatus {
  lobby,
  question,
  reveal,
  finished;

  static LiveStatus byId(String? id) =>
      values.firstWhere((status) => status.name == id, orElse: () => lobby);
}

/// A live game of a quiz, joined by scanning its QR code.
class LiveSession {
  const LiveSession({
    required this.id,
    required this.quizId,
    required this.hostId,
    required this.code,
    required this.status,
    required this.currentIndex,
    required this.questionCount,
    required this.secondsPerQuestion,
    this.questionStartedAt,
    this.targetUserId,
  });

  final String id;
  final String quizId;
  final String hostId;

  /// The six characters in the QR code, also read out loud for anyone who
  /// types it in.
  final String code;
  final LiveStatus status;

  /// -1 before the first question.
  final int currentIndex;
  final int questionCount;
  final int secondsPerQuestion;

  /// From the server's clock, when the open question started.
  final DateTime? questionStartedAt;

  /// The only player who may answer the open question, or null when it is for
  /// everyone.
  final String? targetUserId;

  bool isFor(String? userId) => targetUserId == null || targetUserId == userId;

  bool get isLastQuestion => currentIndex + 1 >= questionCount;

  /// Seconds left to answer the open question, as of [now].
  int secondsLeft(DateTime now) {
    final started = questionStartedAt;
    if (status != LiveStatus.question || started == null) return 0;
    final elapsed = now.difference(started).inMilliseconds / 1000;
    return (secondsPerQuestion - elapsed).ceil().clamp(0, secondsPerQuestion);
  }

  static LiveSession fromRow(Map<String, dynamic> row) => LiveSession(
        id: row['id'] as String,
        quizId: row['quiz_id'] as String,
        hostId: row['host_id'] as String,
        code: row['code'] as String,
        status: LiveStatus.byId(row['status'] as String?),
        currentIndex: (row['current_index'] as num?)?.toInt() ?? -1,
        questionCount: (row['question_count'] as num?)?.toInt() ?? 0,
        secondsPerQuestion: (row['seconds_per_question'] as num?)?.toInt() ?? 20,
        questionStartedAt: DateTime.tryParse(row['question_started_at'] as String? ?? ''),
        targetUserId: row['target_user_id'] as String?,
      );
}

class LivePlayer {
  const LivePlayer({required this.userId, required this.nickname, required this.score});

  final String userId;
  final String nickname;
  final int score;

  static LivePlayer fromRow(Map<String, dynamic> row) => LivePlayer(
        userId: row['user_id'] as String,
        nickname: row['nickname'] as String? ?? '',
        score: (row['score'] as num?)?.toInt() ?? 0,
      );
}

/// The open question as a player sees it: [correctIndex] stays null until
/// the organizer reveals the answer.
class LiveQuestion {
  const LiveQuestion({
    required this.index,
    required this.kind,
    required this.prompt,
    required this.options,
    this.reference,
    this.image,
    this.correctIndex,
  });

  final int index;
  final QuizItemKind kind;
  final String prompt;
  final List<String> options;
  final String? reference;
  final String? image;
  final int? correctIndex;

  static LiveQuestion fromJson(Map<String, dynamic> json) => LiveQuestion(
        index: (json['index'] as num).toInt(),
        kind: QuizItemKind.byId(json['kind'] as String?),
        prompt: json['prompt'] as String? ?? '',
        options: [for (final option in json['options'] as List? ?? const []) '$option'],
        reference: json['reference'] as String?,
        image: json['image'] as String?,
        correctIndex: (json['correct_index'] as num?)?.toInt(),
      );
}

/// The name [userId] plays under, or null when there is no such player.
String? nicknameOf(Iterable<LivePlayer> players, String? userId) {
  for (final player in players) {
    if (player.userId == userId) return player.nickname;
  }
  return null;
}

/// Highest score first; ties keep the order they joined in.
List<LivePlayer> rankPlayers(Iterable<LivePlayer> players) {
  final list = players.toList();
  final order = {for (var i = 0; i < list.length; i++) list[i].userId: i};
  list.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : order[a.userId]!.compareTo(order[b.userId]!);
  });
  return list;
}
