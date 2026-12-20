import '../entities/live_session.dart';
import '../entities/quiz.dart';

/// Something the reader can act on went wrong, already in plain Spanish.
class QuizFailure implements Exception {
  const QuizFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The quizzes people write, and their moderation.
abstract class QuizRepository {
  /// The signed-in reader's own quizzes, most recently changed first.
  Future<List<Quiz>> myQuizzes();

  /// Every quiz, for an administrator.
  Future<List<Quiz>> allQuizzes();

  /// One quiz with its questions.
  Future<Quiz> load(String id);

  /// Creates or updates [quiz] with its questions; returns its id.
  Future<String> save(Quiz quiz);

  Future<void> delete(String id);

  /// Administrators only.
  Future<void> setHidden(String id, bool hidden);

  Future<bool> isAdmin();

  /// The church the reader gave last time, to fill in the next quiz.
  Future<String?> myChurch();

  Future<void> saveChurch(String church);
}

/// The live games played with a QR code.
abstract class LiveSessionRepository {
  /// Opens a game of [quizId]; only its owner can.
  Future<LiveSession> start(String quizId);

  /// Joins the open game with [code]; returns its id.
  Future<String> join(String code, String nickname);

  /// The game as it changes, for everyone in it.
  Stream<LiveSession?> watch(String sessionId);

  Stream<List<LivePlayer>> watchPlayers(String sessionId);

  /// The open question, without its answer until it is revealed.
  Future<LiveQuestion?> currentQuestion(String sessionId);

  Future<void> answer(String sessionId, int index, int choice);

  /// How many players have answered question [index] (organizer only).
  Future<int> answerCount(String sessionId, int index);

  /// Moves the game one step on (organizer only).
  Future<LiveSession> advance(String sessionId);

  /// Opens the next question for [userId] alone (organizer only).
  Future<LiveSession> askPlayer(String sessionId, String userId);

  Future<void> finish(String sessionId);
}
