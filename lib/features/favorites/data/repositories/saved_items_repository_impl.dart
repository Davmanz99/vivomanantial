import '../../domain/entities/saved_item.dart';
import '../../domain/repositories/saved_items_repository.dart';
import '../datasources/saved_items_local_data_source.dart';

class SavedItemsRepositoryImpl implements SavedItemsRepository {
  SavedItemsRepositoryImpl(this._dataSource);

  final SavedItemsLocalDataSource _dataSource;

  @override
  List<SavedItem> load() => _dataSource.readAll();

  @override
  Future<void> save(List<SavedItem> items) => _dataSource.writeAll(items);
}
