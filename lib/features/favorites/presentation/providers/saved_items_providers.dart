import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/datasources/saved_items_local_data_source.dart';
import '../../data/repositories/saved_items_repository_impl.dart';
import '../../domain/entities/saved_item.dart';
import '../../domain/repositories/saved_items_repository.dart';

final savedItemsRepositoryProvider = Provider<SavedItemsRepository>((ref) {
  return SavedItemsRepositoryImpl(
    SavedItemsLocalDataSource(ref.watch(sharedPreferencesProvider)),
  );
});

final savedItemsProvider =
    NotifierProvider<SavedItemsController, List<SavedItem>>(SavedItemsController.new);

/// Owns the saved list. Synchronous throughout: the data already sits in
/// preferences loaded before `runApp`, so tapping the save icon can flip the
/// state in the same frame instead of showing a spinner on a bookmark.
class SavedItemsController extends Notifier<List<SavedItem>> {
  @override
  List<SavedItem> build() {
    final items = ref.watch(savedItemsRepositoryProvider).load();
    // Newest first — the saved screen is far more often "what did I mark on
    // Sunday" than an archive to scroll from the beginning.
    return [...items]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  }

  bool isSaved(String key) => state.any((item) => item.key == key);

  /// Saves [item] if absent, removes it if present. Returns the resulting
  /// state so the caller can word its confirmation without re-reading.
  bool toggle(SavedItem item) {
    final wasSaved = isSaved(item.key);
    if (wasSaved) {
      remove(item.key);
    } else {
      _commit([item, ...state]);
    }
    return !wasSaved;
  }

  void remove(String key) {
    _commit(state.where((item) => item.key != key).toList());
  }

  /// Puts [item] back at its original position — the undo path for a
  /// removal made by swiping in the saved list.
  void restore(SavedItem item, int index) {
    final next = [...state];
    next.insert(index.clamp(0, next.length), item);
    _commit(next);
  }

  void _commit(List<SavedItem> items) {
    state = items;
    ref.read(savedItemsRepositoryProvider).save(items);
  }
}

/// Whether a specific piece of content is saved. Exposed as a family so a
/// save button rebuilds only when its own entry changes, not on every save
/// anywhere in the app.
final isSavedProvider = Provider.family<bool, String>((ref, key) {
  return ref.watch(savedItemsProvider).any((item) => item.key == key);
});
