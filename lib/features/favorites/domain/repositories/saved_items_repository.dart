import '../entities/saved_item.dart';

/// Reads and writes the reader's saved items. Synchronous because the whole
/// list lives in already-loaded preferences — the UI can toggle a save
/// without an await, and the write is fire-and-forget.
abstract class SavedItemsRepository {
  List<SavedItem> load();

  Future<void> save(List<SavedItem> items);
}
