import '../entities/service_order.dart';

/// Reads and writes every prepared service. Synchronous on the way in, like
/// the saved list: the data sits in preferences loaded before `runApp`, so
/// reordering a row mid-service never waits on storage.
abstract class ServiceOrderRepository {
  ServiceBook load();

  Future<void> save(ServiceBook book);
}
