import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../quizzes/presentation/providers/quiz_providers.dart' show quizWebAppUrl;
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/datasources/shared_service_remote_data_source.dart';
import '../../domain/entities/service_order.dart';
import 'service_order_providers.dart';

/// The in-app route that opens a shared service.
String sharedServiceRoute(String code) => '/compartido/$code';

/// The link that is sent to the team. The web version, like the quiz QR
/// codes, so it opens for anyone; Android hands it to the app when it is
/// installed (see `quiz_links.dart`).
String sharedServiceUrl(String code) => '$quizWebAppUrl#${sharedServiceRoute(code)}';

final sharedServiceRemoteProvider = Provider<SharedServiceRemoteDataSource?>((ref) {
  if (!ref.watch(supabaseReadyProvider)) return null;
  return SharedServiceRemoteDataSource(Supabase.instance.client);
});

const _sharesKey = 'service_shares';

final sharedServicesProvider =
    NotifierProvider<SharedServicesController, Map<String, String>>(SharedServicesController.new);

/// Which of the leader's services are shared, by service id, with their code.
///
/// While a service is shared, every change to it is republished a few
/// seconds after the last edit, so the team's link always shows the latest
/// version without anyone pressing anything. Deleting the service stops
/// sharing it.
class SharedServicesController extends Notifier<Map<String, String>> {
  final _pending = <String, Timer>{};

  static const _debounce = Duration(seconds: 3);

  SharedServiceRemoteDataSource? get _remote => ref.read(sharedServiceRemoteProvider);

  @override
  Map<String, String> build() {
    ref.onDispose(() {
      for (final timer in _pending.values) {
        timer.cancel();
      }
      _pending.clear();
    });

    ref.listen(authUserProvider, (previous, next) {
      if (next == null) {
        _store(const {});
      } else if (next.id != previous?.id) {
        unawaited(_loadFromAccount());
      }
    }, fireImmediately: true);

    ref.listen(serviceOrderProvider, (previous, next) {
      if (previous == null) return;
      _onBookChanged(previous, next);
    });

    return _read();
  }

  Map<String, String> _read() {
    final raw = ref.read(sharedPreferencesProvider).getString(_sharesKey);
    if (raw == null) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is String)
            entry.key as String: entry.value as String,
      };
    } on FormatException {
      return const {};
    }
  }

  void _store(Map<String, String> shares) {
    state = shares;
    ref.read(sharedPreferencesProvider).setString(_sharesKey, jsonEncode(shares));
  }

  /// Picks up services shared from the leader's other devices.
  Future<void> _loadFromAccount() async {
    final remote = _remote;
    if (remote == null) return;
    try {
      _store(await remote.mine());
    } catch (error) {
      debugPrint('No se pudieron leer los cultos compartidos: $error');
    }
  }

  String? codeFor(String orderId) => state[orderId];

  /// Shares [order] and returns its code. Throws [SharedServiceFailure].
  Future<String> share(ServiceOrder order) async {
    final remote = _remote;
    if (remote == null) {
      throw const SharedServiceFailure('Compartir necesita conexión.');
    }
    final code = await remote.share(order);
    _store({...state, order.id: code});
    return code;
  }

  /// Stops sharing: the link no longer opens anything.
  Future<void> stop(String orderId) async {
    _pending.remove(orderId)?.cancel();
    final remote = _remote;
    if (remote != null) await remote.unshare(orderId);
    _store({...state}..remove(orderId));
  }

  void _onBookChanged(ServiceBook previous, ServiceBook next) {
    if (state.isEmpty) return;
    final before = {for (final order in previous.orders) order.id: order};
    final after = {for (final order in next.orders) order.id: order};

    for (final id in state.keys.toList()) {
      final order = after[id];
      if (order == null) {
        if (before.containsKey(id)) unawaited(_stopQuietly(id));
      } else if (!identical(before[id], order)) {
        _pending.remove(id)?.cancel();
        _pending[id] = Timer(_debounce, () {
          _pending.remove(id);
          unawaited(_republish(id));
        });
      }
    }
  }

  Future<void> _republish(String orderId) async {
    final remote = _remote;
    if (remote == null || ref.read(authUserProvider) == null) return;
    final order = ref.read(serviceOrderProvider).orders.where((o) => o.id == orderId).firstOrNull;
    if (order == null) return;
    try {
      await remote.share(order);
    } catch (error) {
      debugPrint('No se pudo actualizar el culto compartido: $error');
    }
  }

  Future<void> _stopQuietly(String orderId) async {
    try {
      await stop(orderId);
    } catch (error) {
      debugPrint('No se pudo dejar de compartir el culto: $error');
    }
  }
}

/// A service someone shared, as the team sees it. Null if the code opens
/// nothing.
final sharedServiceProvider =
    FutureProvider.autoDispose.family<SharedService?, String>((ref, code) async {
  final remote = ref.watch(sharedServiceRemoteProvider);
  if (remote == null) {
    throw const SharedServiceFailure('Esta versión de la app no puede abrir cultos compartidos.');
  }
  return remote.fetch(code);
});
