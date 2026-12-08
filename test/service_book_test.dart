import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/service/domain/entities/service_item.dart';
import 'package:vivo_manantial/features/service/domain/entities/service_order.dart';
import 'package:vivo_manantial/features/service/presentation/providers/service_order_providers.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

const _hymn = ServiceItem(kind: ServiceItemKind.hymn, id: '23', title: 'Himno 23');
const _prayer = ServiceItem(kind: ServiceItemKind.moment, id: '1', title: 'Oración');

Future<ProviderContainer> _container([Map<String, Object> stored = const {}]) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('starts on one empty service rather than on nothing', () async {
    final container = await _container();
    final book = container.read(serviceOrderProvider);

    expect(book.orders, hasLength(1));
    expect(book.current.items, isEmpty);
    expect(book.currentId, book.orders.single.id);
  });

  test('a new service leaves the one before it untouched', () async {
    final container = await _container();
    final controller = container.read(serviceOrderProvider.notifier);

    controller.add(_hymn);
    final first = container.read(serviceOrderProvider).currentId;

    controller.newOrder('Culto especial');

    final book = container.read(serviceOrderProvider);
    expect(book.orders, hasLength(2));
    expect(book.current.name, 'Culto especial');
    expect(book.current.items, isEmpty);
    // The point of the whole feature: preparing the next one costs nothing.
    expect(book.orders.firstWhere((o) => o.id == first).items.single.key, _hymn.key);
  });

  test('switching back returns the service exactly as it was left', () async {
    final container = await _container();
    final controller = container.read(serviceOrderProvider.notifier);

    controller.add(_hymn);
    controller.add(_prayer);
    final first = container.read(serviceOrderProvider).currentId;

    controller.newOrder('Otro');
    controller.openOrder(first);

    expect(
      container.read(serviceItemsProvider).map((item) => item.key),
      [_hymn.key, _prayer.key],
    );
  });

  test('editing one service never touches another', () async {
    final container = await _container();
    final controller = container.read(serviceOrderProvider.notifier);

    controller.add(_hymn);
    final first = container.read(serviceOrderProvider).currentId;
    controller.newOrder('Otro');
    controller.add(_prayer);

    final book = container.read(serviceOrderProvider);
    expect(book.orders.firstWhere((o) => o.id == first).items, hasLength(1));
    expect(book.current.items.single.key, _prayer.key);
  });

  test('deleting the last service leaves an empty one, not a void', () async {
    final container = await _container();
    final controller = container.read(serviceOrderProvider.notifier);

    controller.add(_hymn);
    controller.deleteOrder(container.read(serviceOrderProvider).currentId);

    final book = container.read(serviceOrderProvider);
    expect(book.orders, hasLength(1));
    expect(book.current.items, isEmpty);
  });

  test('a deleted service comes back whole', () async {
    final container = await _container();
    final controller = container.read(serviceOrderProvider.notifier);

    controller.add(_hymn);
    controller.renameCurrent('Domingo');
    final removed = container.read(serviceOrderProvider).current;

    controller.deleteOrder(removed.id);
    controller.restoreOrder(removed);

    final book = container.read(serviceOrderProvider);
    expect(book.current.name, 'Domingo');
    expect(book.current.items.single.key, _hymn.key);
  });

  test('the order stored by the single-service build is carried over', () async {
    final container = await _container({
      'service_order': [jsonEncode(_hymn.toJson())],
    });

    final book = container.read(serviceOrderProvider);
    expect(book.orders, hasLength(1));
    expect(book.current.items.single.key, _hymn.key);
    expect(book.current.name, defaultOrderName(DateTime.now()));
  });

  test('survives a stored current id pointing at a service that is gone', () async {
    final order = ServiceOrder(id: 'a', name: 'Culto', savedAt: DateTime(2026, 8, 5));
    final container = await _container({
      'service_orders': [jsonEncode(order.toJson())],
      'service_current_order': 'borrado',
    });

    expect(container.read(serviceOrderProvider).current.id, 'a');
  });
}
