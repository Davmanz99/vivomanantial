import 'dart:math';

import 'service_item.dart';

final _random = Random();

/// A fresh identifier for a service or a moment.
///
/// Salted, not just timestamped: `DateTime.now()` resolves to about a
/// millisecond on Windows, so two things created in the same millisecond —
/// the empty service made while loading and the one made by the tap right
/// after it — came out with the same id. Two records sharing an id are then
/// edited as one, which is how a point written into the new service also
/// appeared in the old one.
String newServiceId() => '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(0xFFFFFF)}';

const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// What a service is called when nobody has named it: the day it was made
/// for. A list of "Culto sin título" tells you nothing about which one is
/// the one you prepared last Sunday.
String defaultOrderName(DateTime date) => 'Culto del ${date.day} de ${_months[date.month - 1]}';

/// One prepared service, kept whole.
///
/// Orders stopped being a single list the moment they became worth
/// preparing: a good one gets reused, a special service gets built alongside
/// the ordinary one, and neither should cost you the other.
class ServiceOrder {
  const ServiceOrder({
    required this.id,
    required this.name,
    required this.savedAt,
    this.items = const [],
  });

  final String id;
  final String name;

  /// When it was last touched. What the list of services sorts by, because
  /// the one you are working on is the one you want at the top.
  final DateTime savedAt;

  final List<ServiceItem> items;

  ServiceOrder copyWith({String? name, DateTime? savedAt, List<ServiceItem>? items}) {
    return ServiceOrder(
      id: id,
      name: name ?? this.name,
      savedAt: savedAt ?? this.savedAt,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'savedAt': savedAt.toIso8601String(),
        'items': items.map((item) => item.toJson()).toList(),
      };

  static ServiceOrder? tryFromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String || name is! String) return null;

    final rawItems = json['items'];
    return ServiceOrder(
      id: id,
      name: name,
      savedAt: DateTime.tryParse(json['savedAt'] as String? ?? '') ?? DateTime.now(),
      items: rawItems is! List
          ? const []
          : rawItems
              .whereType<Map<String, dynamic>>()
              .map(ServiceItem.tryFromJson)
              .whereType<ServiceItem>()
              .toList(),
    );
  }
}

/// Every service the app is holding, and which one is open.
///
/// Never empty: there is always a service being edited, even if it is an
/// untouched one made a second ago. A screen that has to cope with "no
/// current order" is a screen with a state nobody ever wants to see.
class ServiceBook {
  const ServiceBook({required this.orders, required this.currentId});

  final List<ServiceOrder> orders;
  final String currentId;

  ServiceOrder get current {
    for (final order in orders) {
      if (order.id == currentId) return order;
    }
    return orders.first;
  }

  List<ServiceItem> get items => current.items;

  /// A book holding one empty, unnamed service — where a reader who has
  /// never opened the screen starts.
  static ServiceBook empty([DateTime? now]) {
    final date = now ?? DateTime.now();
    final order = ServiceOrder(
      id: newServiceId(),
      name: defaultOrderName(date),
      savedAt: date,
    );
    return ServiceBook(orders: [order], currentId: order.id);
  }

  /// Replaces the open service, stamping it as the most recently touched.
  ServiceBook withCurrent(ServiceOrder order) {
    return ServiceBook(
      orders: [
        for (final existing in orders)
          existing.id == order.id ? order.copyWith(savedAt: DateTime.now()) : existing,
      ],
      currentId: order.id,
    );
  }
}
