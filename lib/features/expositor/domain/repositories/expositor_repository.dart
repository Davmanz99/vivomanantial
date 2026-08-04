import '../entities/expositor_class.dart';

abstract class ExpositorRepository {
  Future<List<ExpositorClass>> getAll();
}
