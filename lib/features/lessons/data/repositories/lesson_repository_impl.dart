import '../../domain/entities/lesson.dart';
import '../../domain/repositories/lesson_repository.dart';
import '../datasources/lesson_local_data_source.dart';

class LessonRepositoryImpl implements LessonRepository {
  LessonRepositoryImpl(this._dataSource);

  final LessonLocalDataSource _dataSource;

  @override
  Future<List<Lesson>> getAll() => _dataSource.loadAll();
}
