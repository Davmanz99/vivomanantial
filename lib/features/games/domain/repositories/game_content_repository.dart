import '../entities/quiz_question.dart';
import '../entities/rosco_round.dart';
import '../entities/true_false_statement.dart';
import '../entities/verse_gap.dart';

/// The question banks behind the games. One repository rather than four
/// because they all come from the same place (bundled JSON) and are always
/// read whole.
abstract class GameContentRepository {
  Future<List<QuizQuestion>> getQuizQuestions();

  Future<List<TrueFalseStatement>> getTrueFalseStatements();

  Future<List<VerseGap>> getVerseGaps();

  Future<List<RoscoRound>> getRoscoRounds();
}
