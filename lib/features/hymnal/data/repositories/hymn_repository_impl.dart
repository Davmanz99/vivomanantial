import '../../domain/entities/hymn.dart';
import '../../domain/repositories/hymn_repository.dart';
import '../datasources/hymn_local_data_source.dart';

class HymnRepositoryImpl implements HymnRepository {
  HymnRepositoryImpl(this._dataSource);

  final HymnLocalDataSource _dataSource;

  @override
  Future<List<Hymn>> getAll() => _dataSource.loadAll();
}
