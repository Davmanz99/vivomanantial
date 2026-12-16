import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
import '../../../sync/domain/sync_record.dart';
import '../../../sync/record_sync.dart';
import '../../data/datasources/service_order_local_data_source.dart';
import '../../data/repositories/service_order_repository_impl.dart';
import '../../domain/entities/service_item.dart';
import '../../domain/entities/service_order.dart';
import '../../domain/repositories/service_order_repository.dart';

final serviceOrderRepositoryProvider = Provider<ServiceOrderRepository>((ref) {
  return ServiceOrderRepositoryImpl(
    ServiceOrderLocalDataSource(ref.watch(sharedPreferencesProvider)),
  );
});

final serviceOrderProvider =
    NotifierProvider<ServiceOrderController, ServiceBook>(ServiceOrderController.new);

/// The points of the service currently open. What almost every screen wants,
/// and what none of them should have to reach through the book to get.
final serviceItemsProvider = Provider<List<ServiceItem>>((ref) {
  return ref.watch(serviceOrderProvider).items;
});

/// Owns every prepared service and which one is open.
///
/// Order is the whole point: points stay exactly where they were put, and
/// nothing is ever sorted behind the leader's back.
///
/// With an account, every service follows the leader to every device — one
/// record per service, the most recent edit wins. Which one is open stays
/// per device. The empty service the app makes so the screen is never blank
/// is not sent until something is put in it.
class ServiceOrderController extends Notifier<ServiceBook> with SyncedRecords {
  @override
  String get syncKind => 'service_order';

  @override
  ServiceBook build() {
    watchAccount();
    return ref.watch(serviceOrderRepositoryProvider).load();
  }

  List<ServiceItem> get items => state.items;

  bool contains(String key) => items.any((item) => item.key == key);

  /// Appends [item] if absent, removes it if present. Returns whether it is
  /// now in the order, so the caller can word its confirmation without
  /// re-reading. New points go to the end — an order is built in the order
  /// it will be run.
  bool toggle(ServiceItem item) {
    final wasIn = contains(item.key);
    if (wasIn) {
      remove(item.key);
    } else {
      _commit([...items, item]);
    }
    return !wasIn;
  }

  void add(ServiceItem item) {
    if (contains(item.key)) return;
    _commit([...items, item]);
  }

  /// Replaces the point with the same [ServiceItem.key], leaving it exactly
  /// where it sits — editing a point's notes must never move it.
  void update(ServiceItem item) {
    _commit([
      for (final existing in items) existing.key == item.key ? item : existing,
    ]);
  }

  /// The point with [key], or `null` once it has been removed. The editor
  /// reads through this so it never holds a stale copy of what it is editing.
  ServiceItem? byKey(String key) {
    for (final item in items) {
      if (item.key == key) return item;
    }
    return null;
  }

  void remove(String key) {
    _commit(items.where((item) => item.key != key).toList());
  }

  /// Puts [item] back at [index] — the undo path for a point removed by
  /// swiping or by the button, which matters more here than in the saved
  /// list: a mistaken tap during the service loses the next thing to do.
  void restore(ServiceItem item, int index) {
    final next = [...items];
    next.insert(index.clamp(0, next.length), item);
    _commit(next);
  }

  /// Moves the point at [oldIndex] to [newIndex], where [newIndex] is already
  /// adjusted for the row being lifted out — the convention
  /// `ReorderableListView.onReorderItem` reports with.
  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= items.length) return;
    final next = [...items];
    final item = next.removeAt(oldIndex);
    next.insert(newIndex.clamp(0, next.length), item);
    _commit(next);
  }

  void clear() => _commit(const []);

  /// Starts a fresh service and opens it, leaving every other one untouched.
  ///
  /// This is what replaced emptying the list: a good order is worth keeping,
  /// and preparing next Sunday should never be paid for with last Sunday's.
  void newOrder([String? name]) {
    final now = DateTime.now();
    final order = ServiceOrder(
      id: newServiceId(),
      name: (name ?? '').trim().isEmpty ? defaultOrderName(now) : name!.trim(),
      savedAt: now,
    );
    _save(ServiceBook(orders: [...state.orders, order], currentId: order.id));
  }

  /// Adds a copy of someone else's shared service as a new one of the
  /// reader's own, and opens it. A copy, under a new id: editing it must
  /// never be mistaken for the original.
  void addCopy(ServiceOrder order) {
    final copy = ServiceOrder(
      id: newServiceId(),
      name: order.name,
      savedAt: DateTime.now(),
      items: order.items,
    );
    _save(ServiceBook(orders: [...state.orders, copy], currentId: copy.id));
  }

  void openOrder(String id) {
    if (!state.orders.any((order) => order.id == id)) return;
    _save(ServiceBook(orders: state.orders, currentId: id));
  }

  void renameCurrent(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _save(state.withCurrent(state.current.copyWith(name: trimmed)));
  }

  /// Deletes a whole service. The book is never empty, so removing the last
  /// one leaves a fresh empty service in its place rather than a screen with
  /// nothing to show and no way forward.
  void deleteOrder(String id) {
    final remaining = state.orders.where((order) => order.id != id).toList();
    if (remaining.isEmpty) {
      _save(ServiceBook.empty(), syncAdded: false);
      return;
    }

    _save(ServiceBook(
      orders: remaining,
      currentId: id == state.currentId ? remaining.first.id : state.currentId,
    ));
  }

  /// Puts a deleted service back, at the end of the list. Used by the undo in
  /// the snackbar, which is the only way back from a delete.
  void restoreOrder(ServiceOrder order) {
    _save(ServiceBook(orders: [...state.orders, order], currentId: order.id));
  }

  void _commit(List<ServiceItem> next) {
    _save(state.withCurrent(state.current.copyWith(items: next)));
  }

  /// [syncAdded] false for a placeholder service the app made on its own.
  void _save(ServiceBook book, {bool syncAdded = true}) {
    final before = {for (final order in state.orders) order.id: order};
    final after = {for (final order in book.orders) order.id: order};
    state = book;
    ref.read(serviceOrderRepositoryProvider).save(book);

    final changed = [
      for (final order in book.orders)
        if (before[order.id] == null ? syncAdded : !identical(before[order.id], order)) order,
    ];
    syncChanged(
      upserts: {for (final order in changed) order.id: order.toJson()},
      deletes: [for (final id in before.keys) if (!after.containsKey(id)) id],
    );
  }

  /// An untouched service the app made itself, never edited or synced.
  bool _isPlaceholder(ServiceOrder order) =>
      order.items.isEmpty && !recordSync.isTracked(order.id);

  @override
  Map<String, LocalRecord> syncSnapshot() => {
        for (final order in state.orders)
          if (!_isPlaceholder(order)) order.id: LocalRecord(order.toJson(), order.savedAt),
      };

  @override
  void syncApply(Map<String, Map<String, dynamic>> live) {
    final fromAccount = {
      for (final json in live.values)
        if (ServiceOrder.tryFromJson(json) case final order?) order.id: order,
    };

    final orders = <ServiceOrder>[
      for (final order in state.orders)
        if (fromAccount.containsKey(order.id))
          fromAccount[order.id]!
        // A placeholder stays only if the account brought nothing to open
        // instead — otherwise it is just an empty extra in the list.
        else if (_isPlaceholder(order) && fromAccount.isEmpty)
          order,
      for (final order in fromAccount.values)
        if (!state.orders.any((existing) => existing.id == order.id)) order,
    ];

    if (orders.isEmpty) {
      final book = ServiceBook.empty();
      state = book;
      ref.read(serviceOrderRepositoryProvider).save(book);
      return;
    }

    final String currentId;
    if (orders.any((order) => order.id == state.currentId)) {
      currentId = state.currentId;
    } else {
      final newest = [...orders]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
      currentId = newest.first.id;
    }
    final book = ServiceBook(orders: orders, currentId: currentId);
    state = book;
    ref.read(serviceOrderRepositoryProvider).save(book);
  }
}

/// A single point of the open service, watched by the editor so it redraws
/// when the point changes and closes itself when the point is gone.
final serviceItemProvider = Provider.family<ServiceItem?, String>((ref, key) {
  for (final item in ref.watch(serviceItemsProvider)) {
    if (item.key == key) return item;
  }
  return null;
});

/// Whether a specific piece of content is already in the open service. A
/// family so each "añadir al culto" button rebuilds only when its own entry
/// changes, not on every change anywhere.
final isInServiceProvider = Provider.family<bool, String>((ref, key) {
  return ref.watch(serviceItemsProvider).any((item) => item.key == key);
});
