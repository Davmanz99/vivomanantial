import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/presentation/providers/auth_providers.dart';

/// The records worth seeing change while the app is open. The rest — the
/// theme, the games — wait for the next time the app comes to the front:
/// nobody wants the type size changing under their eyes.
const liveKinds = {'note', 'saved', 'service_order'};

/// Counts the times another device of the same account said it changed
/// records of a kind. Each one is a reason to fetch them again.
final remoteChangeProvider = StateProvider.family<int, String>((ref, kind) => 0);

/// Tells the account's other open devices that something changed.
///
/// Only *that* it changed travels this way, never the note itself: whoever
/// hears it asks the account for the records, with the same permissions as
/// always. Missing a signal loses nothing, since the app also syncs when it
/// opens and when it comes back to the front.
class AccountSignal {
  AccountSignal({required SupabaseClient client, required String userId, required this.onChange})
      : _client = client {
    _channel = client.channel('account-$userId')
      ..onBroadcast(event: _event, callback: _heard)
      ..subscribe((status, error) {
        // Also after the connection drops and returns: whatever was said
        // meanwhile was not heard.
        if (status == RealtimeSubscribeStatus.subscribed) liveKinds.forEach(onChange);
        if (error != null) debugPrint('Aviso entre dispositivos: $status $error');
      });
  }

  static const _event = 'changed';

  final SupabaseClient _client;
  final void Function(String kind) onChange;
  late final RealtimeChannel _channel;

  void _heard(Map<String, dynamic> message) {
    final body = message['payload'];
    final kind = message['kind'] ?? (body is Map ? body['kind'] : null);
    if (kind is String && liveKinds.contains(kind)) onChange(kind);
  }

  Future<void> announce(String kind) async {
    if (!liveKinds.contains(kind)) return;
    try {
      await _channel.sendBroadcastMessage(event: _event, payload: {'kind': kind});
    } catch (error) {
      debugPrint('No se pudo avisar a los otros dispositivos: $error');
    }
  }

  void close() => unawaited(_client.removeChannel(_channel));
}

/// Null with nobody signed in, or in a build without a backend.
final accountSignalProvider = Provider<AccountSignal?>((ref) {
  final userId = ref.watch(authUserProvider.select((user) => user?.id));
  if (userId == null || !ref.watch(supabaseReadyProvider)) return null;
  final signal = AccountSignal(
    client: Supabase.instance.client,
    userId: userId,
    onChange: (kind) => ref.read(remoteChangeProvider(kind).notifier).state++,
  );
  ref.onDispose(signal.close);
  return signal;
});
