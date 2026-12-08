import '../../domain/entities/service_order.dart';
import '../../domain/repositories/service_order_repository.dart';
import '../datasources/service_order_local_data_source.dart';

class ServiceOrderRepositoryImpl implements ServiceOrderRepository {
  ServiceOrderRepositoryImpl(this._dataSource);

  final ServiceOrderLocalDataSource _dataSource;

  @override
  ServiceBook load() => _dataSource.read();

  @override
  Future<void> save(ServiceBook book) => _dataSource.write(book);
}
