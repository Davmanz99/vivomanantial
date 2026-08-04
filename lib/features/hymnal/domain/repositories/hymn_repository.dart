import '../entities/hymn.dart';

abstract class HymnRepository {
  Future<List<Hymn>> getAll();
}
