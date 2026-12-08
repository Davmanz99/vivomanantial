import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/service_item.dart';
import '../../domain/entities/service_order.dart';

// The single list every order used to live in, kept only to be read once and
// carried into the book.
const _legacyKey = 'service_order';

const _ordersKey = 'service_orders';
const _currentKey = 'service_current_order';

/// Persists every prepared service in [SharedPreferences], mirroring how the
/// rest of the app stores its data. A congregation keeps a handful of these,
/// not thousands, so rewriting the lot on every change costs nothing and
/// keeps the format trivial to read back.
class ServiceOrderLocalDataSource {
  ServiceOrderLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  ServiceBook read() {
    final raw = _prefs.getStringList(_ordersKey);
    if (raw == null) return _migrateOrEmpty();

    final orders = <ServiceOrder>[];
    for (final entry in raw) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is! Map<String, dynamic>) continue;
        final order = ServiceOrder.tryFromJson(decoded);
        if (order != null) orders.add(order);
      } on FormatException {
        // Unreadable record — skip it rather than lose every other service.
        continue;
      }
    }

    if (orders.isEmpty) return ServiceBook.empty();

    final current = _prefs.getString(_currentKey);
    return ServiceBook(
      orders: orders,
      // Falls back to the first rather than throwing: the stored id can point
      // at a service that was deleted on another screen.
      currentId: orders.any((order) => order.id == current) ? current! : orders.first.id,
    );
  }

  Future<void> write(ServiceBook book) async {
    await _prefs.setStringList(
      _ordersKey,
      book.orders.map((order) => jsonEncode(order.toJson())).toList(),
    );
    await _prefs.setString(_currentKey, book.currentId);
  }

  /// Carries the order stored by the build that only had one into the book,
  /// so nobody opens the update to find last Sunday's service gone.
  ServiceBook _migrateOrEmpty() {
    final raw = _prefs.getStringList(_legacyKey);
    if (raw == null || raw.isEmpty) return ServiceBook.empty();

    final items = <ServiceItem>[];
    for (final entry in raw) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is! Map<String, dynamic>) continue;
        final item = ServiceItem.tryFromJson(decoded);
        if (item != null) items.add(_foldLegacyPassages(item, decoded));
      } on FormatException {
        continue;
      }
    }

    final book = ServiceBook.empty();
    return book.withCurrent(book.current.copyWith(items: items));
  }

  /// Moves the passages of an older record into the outline, where every
  /// reference now lives: their references are appended as lines of the
  /// notes, and their text is kept so nothing has to be looked up again.
  ServiceItem _foldLegacyPassages(ServiceItem item, Map<String, dynamic> json) {
    final raw = json['passages'];
    if (raw is! List || raw.isEmpty) return item;

    final legacy = raw.map(ServiceBlock.tryFromJson).whereType<ServiceBlock>().toList();
    if (legacy.isEmpty) return item;

    final lines = legacy.map((block) => block.label).whereType<String>();
    final notes = [if (item.notes != null) item.notes!, ...lines].join('\n');

    return item.copyWith(
      notes: notes,
      noteCitations: [...item.noteCitations, ...legacy],
    );
  }
}
