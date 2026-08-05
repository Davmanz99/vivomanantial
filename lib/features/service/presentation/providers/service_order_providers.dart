import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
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
class ServiceOrderController extends Notifier<ServiceBook> {
  @override
  ServiceBook build() => ref.watch(serviceOrderRepositoryProvider).load();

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
      _save(ServiceBook.empty());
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

  void _save(ServiceBook book) {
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
