import '../../domain/entities/quiz_question.dart';
import '../../domain/entities/rosco_round.dart';
import '../../domain/entities/true_false_statement.dart';
import '../../domain/entities/verse_gap.dart';
import '../../domain/repositories/game_content_repository.dart';
import '../datasources/game_content_local_data_source.dart';

class GameContentRepositoryImpl implements GameContentRepository {
  GameContentRepositoryImpl(this._dataSource);

  final GameContentLocalDataSource _dataSource;

  @override
  Future<List<QuizQuestion>> getQuizQuestions() => _dataSource.loadQuizQuestions();

  @override
  Future<List<TrueFalseStatement>> getTrueFalseStatements() =>
      _dataSource.loadTrueFalseStatements();

  @override
  Future<List<VerseGap>> getVerseGaps() => _dataSource.loadVerseGaps();

  @override
  Future<List<RoscoRound>> getRoscoRounds() => _dataSource.loadRoscoRounds();
}
