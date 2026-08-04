import '../../domain/entities/daily_verse.dart';
import '../../domain/repositories/daily_verse_repository.dart';
import '../datasources/daily_verse_local_data_source.dart';

class DailyVerseRepositoryImpl implements DailyVerseRepository {
  DailyVerseRepositoryImpl(this._dataSource);

  final DailyVerseLocalDataSource _dataSource;

  @override
  Future<List<DailyVerse>> getAll() => _dataSource.loadAll();
}
