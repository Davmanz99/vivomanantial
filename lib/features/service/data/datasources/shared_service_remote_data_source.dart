import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/service_order.dart';

/// A service someone shared, as whoever opens the link sees it.
class SharedService {
  const SharedService({required this.order, required this.updatedAt});

  final ServiceOrder order;

  /// When the leader last changed it — shown so the team can tell they are
  /// looking at the latest version.
  final DateTime updatedAt;
}

class SharedServiceFailure implements Exception {
  const SharedServiceFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The shared services in Supabase (see `shared_services` in
/// `supabase/migrations/20261211000000_user_records.sql`). Everything goes
/// through functions on the server: nobody can list other people's services,
/// only open one whose code they were given.
class SharedServiceRemoteDataSource {
  SharedServiceRemoteDataSource(this._client);

  final SupabaseClient _client;

  /// Publishes [order] (or its latest version) and returns its code, the
  /// same one every time for the same service.
  Future<String> share(ServiceOrder order) async {
    try {
      final code = await _client.rpc<String>(
        'share_service',
        params: {'p_order_id': order.id, 'p_data': order.toJson()},
      );
      return code;
    } on PostgrestException catch (error) {
      throw SharedServiceFailure(
        error.code == 'P0001'
            ? error.message
            : 'No se pudo compartir el culto. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
  }

  Future<void> unshare(String orderId) async {
    try {
      await _client.rpc<void>('unshare_service', params: {'p_order_id': orderId});
    } on PostgrestException {
      throw const SharedServiceFailure(
        'No se pudo dejar de compartir. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
  }

  /// The services this account has shared, by service id.
  Future<Map<String, String>> mine() async {
    final rows = await _client.rpc<List<dynamic>>('my_shared_services');
    return {
      for (final row in rows.whereType<Map<String, dynamic>>())
        if (row['order_id'] is String && row['code'] is String)
          row['order_id'] as String: row['code'] as String,
    };
  }

  /// The service shared under [code], or null if there is none (it was
  /// never shared, or the leader stopped sharing it).
  Future<SharedService?> fetch(String code) async {
    final Object? result;
    try {
      result = await _client.rpc<Object?>('get_shared_service', params: {'p_code': code});
    } on PostgrestException {
      throw const SharedServiceFailure(
        'No se pudo abrir el culto compartido. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
    if (result is! Map<String, dynamic>) return null;
    final data = result['data'];
    if (data is! Map<String, dynamic>) return null;
    final order = ServiceOrder.tryFromJson(data);
    if (order == null) return null;
    return SharedService(
      order: order,
      updatedAt: DateTime.tryParse(result['updated_at'] as String? ?? '')?.toLocal() ?? order.savedAt,
    );
  }
}
