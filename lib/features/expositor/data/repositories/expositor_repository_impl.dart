import '../../domain/entities/expositor_class.dart';
import '../../domain/repositories/expositor_repository.dart';
import '../datasources/expositor_local_data_source.dart';

class ExpositorRepositoryImpl implements ExpositorRepository {
  ExpositorRepositoryImpl(this._dataSource);

  final ExpositorLocalDataSource _dataSource;

  @override
  Future<List<ExpositorClass>> getAll() => _dataSource.loadAll();
}
