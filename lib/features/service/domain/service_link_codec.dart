import 'dart:convert';

import 'package:archive/archive.dart';

import 'entities/service_item.dart';
import 'entities/service_order.dart';

/// Packs a whole service into the text of a link, and back.
///
/// The order travels in the link itself, so sending it needs no account, no
/// server and no connection. To keep the link short, whatever the app on the
/// other side already has — lyrics, Bible text — is left out, and looked up
/// there again (see `receivedServiceProvider`).
abstract final class ServiceLinkCodec {
  /// Changes if the format ever does, so an old app says it cannot read the
  /// link instead of misreading it.
  static const _version = '1';

  /// Closes every link. Base64 can end in `-` or `_`, which chat apps leave
  /// out when they turn a text into a link; a letter is always included.
  static const _end = 'z';

  /// Far more than any real service; a link past it was not made by the app.
  static const _maxLength = 64 * 1024;

  static String encode(ServiceOrder order) {
    final json = jsonEncode({
      'name': order.name,
      'items': [for (final item in order.items) _pack(item)],
    });
    final bytes = const ZLibEncoder().encode(utf8.encode(json));
    return '$_version${base64Url.encode(bytes).replaceAll('=', '')}$_end';
  }

  /// The service in [data], or null when the link is damaged, cut short or
  /// made by something else. Its lyrics and verses are still missing.
  static ServiceOrder? decode(String data) {
    if (data.length < 3 || data.length > _maxLength) return null;
    if (!data.startsWith(_version) || !data.endsWith(_end)) return null;
    try {
      final body = base64Url.normalize(data.substring(1, data.length - 1));
      final bytes = const ZLibDecoder().decodeBytes(base64Url.decode(body));
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final order = ServiceOrder.tryFromJson({...json, 'id': newServiceId()});
      if (order == null) return null;

      // Rows are keyed by the point's key, so a repeated one would break the
      // list. The app never makes them, but a link can come from anywhere.
      final seen = <String>{};
      return order.copyWith(items: [
        for (final item in order.items)
          if (seen.add(item.key)) _withSafeRoute(item),
      ]);
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _pack(ServiceItem item) {
    final json = item.toJson()..remove('noteCitations');
    if (item.kind == ServiceItemKind.hymn || item.kind == ServiceItemKind.verse) {
      json.remove('slides');
    }
    return json;
  }

  /// Keeps a point's route only if it opens what the point says it is.
  static ServiceItem _withSafeRoute(ServiceItem item) {
    final route = item.route;
    final safe = route != null &&
        switch (item.kind) {
          ServiceItemKind.hymn => route == '/hymnal/${int.tryParse(item.id)}',
          ServiceItemKind.verse => route.startsWith('/bible/'),
          ServiceItemKind.lesson => route.startsWith('/lessons/'),
          ServiceItemKind.moment => false,
        };
    return ServiceItem(
      kind: item.kind,
      id: item.id,
      title: item.title,
      subtitle: item.subtitle,
      route: safe ? route : null,
      slides: item.slides,
      notes: item.notes,
    );
  }
}
