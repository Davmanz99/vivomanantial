import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'cast_discovery.dart';

/// Puts a web page on a Chromecast, speaking the Cast protocol (CASTV2)
/// directly: a TLS socket on port 8009 carrying length-prefixed protobuf
/// messages whose payload is JSON.
///
/// A Chromecast only runs registered receiver apps, never an arbitrary URL.
/// DashCast is a public receiver whose only job is to open the URL it is
/// sent; with `force` it navigates the whole receiver to it, which is what
/// lets a plain `http://` page on the local network load. From then on the
/// TV is just one more screen of the cast server, kept in step over the
/// same event stream as the projector.
class ChromecastSession {
  ChromecastSession(this.device);

  final CastDevice device;

  static const _dashCastAppId = '84912283';
  static const _nsConnection = 'urn:x-cast:com.google.cast.tp.connection';
  static const _nsHeartbeat = 'urn:x-cast:com.google.cast.tp.heartbeat';
  static const _nsReceiver = 'urn:x-cast:com.google.cast.receiver';
  static const _nsDashCast = 'urn:x-cast:com.madmod.dashcast';
  static const _sender = 'sender-vm';

  SecureSocket? _socket;
  final _buffer = BytesBuilder();
  Timer? _heartbeat;
  int _requestId = 1;
  String? _sessionId;
  final _status = StreamController<Map<String, dynamic>>.broadcast();
  final _closed = Completer<void>();

  /// Completes when the TV is taken by something else (someone casts
  /// YouTube to it) or the connection drops.
  Future<void> get closed => _closed.future;

  bool get isOpen => _socket != null && !_closed.isCompleted;

  Future<void> cast(String url) async {
    final socket = await SecureSocket.connect(
      device.host,
      device.port,
      // Every Chromecast presents a self-signed certificate.
      onBadCertificate: (_) => true,
      timeout: const Duration(seconds: 6),
    );
    _socket = socket;
    socket.listen(_onData, onDone: _finish, onError: (_) => _finish(), cancelOnError: true);

    _send(_nsConnection, 'receiver-0', {'type': 'CONNECT'});
    _heartbeat = Timer.periodic(const Duration(seconds: 5), (_) {
      _send(_nsHeartbeat, 'receiver-0', {'type': 'PING'});
    });

    // A DashCast already running (from an earlier cast, ours or the app's
    // before a restart) has navigated away to its page and no longer hears
    // anything sent to it: a new URL would be silently ignored and the TV
    // would keep the old page. So it is stopped first and launched fresh.
    final current = _status.stream.first.timeout(const Duration(seconds: 6));
    _send(_nsReceiver, 'receiver-0', {'type': 'GET_STATUS', 'requestId': _requestId++});
    final running = _dashCastApp(await current);
    if (running != null) {
      final stopped =
          _status.stream.firstWhere((status) => _dashCastApp(status) == null).timeout(const Duration(seconds: 10));
      _send(_nsReceiver, 'receiver-0', {
        'type': 'STOP',
        'sessionId': running['sessionId'],
        'requestId': _requestId++,
      });
      await stopped;
    }

    final launched =
        _status.stream.map(_dashCastApp).firstWhere((app) => app != null).timeout(const Duration(seconds: 20));
    _send(_nsReceiver, 'receiver-0', {
      'type': 'LAUNCH',
      'appId': _dashCastAppId,
      'requestId': _requestId++,
    });
    final app = (await launched)!;

    final transport = app['transportId'] as String;
    _sessionId = app['sessionId'] as String?;
    _send(_nsConnection, transport, {'type': 'CONNECT'});
    _send(_nsDashCast, transport, {'url': url, 'force': true, 'reload': false, 'reload_time': 0});
  }

  Map<String, dynamic>? _dashCastApp(Map<String, dynamic> message) {
    final applications = (message['status'] as Map?)?['applications'];
    if (applications is! List) return null;
    for (final app in applications) {
      if (app is Map && app['appId'] == _dashCastAppId && app['transportId'] != null) {
        return Map<String, dynamic>.from(app);
      }
    }
    return null;
  }

  /// Takes the page off the TV and returns it to its idle screen.
  Future<void> stop() async {
    final session = _sessionId;
    if (session != null && isOpen) {
      _send(_nsReceiver, 'receiver-0', {'type': 'STOP', 'sessionId': session, 'requestId': _requestId++});
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    await close();
  }

  Future<void> close() async {
    _heartbeat?.cancel();
    final socket = _socket;
    _socket = null;
    try {
      await socket?.close();
    } catch (_) {}
    _finish();
  }

  void _finish() {
    _heartbeat?.cancel();
    _socket = null;
    if (!_closed.isCompleted) _closed.complete();
  }

  // ---- Framing -------------------------------------------------------

  void _send(String namespace, String destination, Map<String, dynamic> payload) {
    final socket = _socket;
    if (socket == null) return;
    final message = _encode(namespace, destination, jsonEncode(payload));
    final header = ByteData(4)..setUint32(0, message.length);
    try {
      socket.add(header.buffer.asUint8List());
      socket.add(message);
    } catch (_) {
      _finish();
    }
  }

  void _onData(Uint8List chunk) {
    _buffer.add(chunk);
    var bytes = _buffer.takeBytes();
    while (bytes.length >= 4) {
      final length = ByteData.sublistView(bytes, 0, 4).getUint32(0);
      if (bytes.length < 4 + length) break;
      _onMessage(bytes.sublist(4, 4 + length));
      bytes = bytes.sublist(4 + length);
    }
    _buffer.add(bytes);
  }

  void _onMessage(Uint8List raw) {
    final fields = _decode(raw);
    final namespace = fields[4];
    final payload = fields[6];
    if (namespace == null || payload == null) return;
    Map<String, dynamic> json;
    try {
      json = jsonDecode(payload) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final type = json['type'];
    if (namespace == _nsHeartbeat && type == 'PING') {
      _send(_nsHeartbeat, fields[2] ?? 'receiver-0', {'type': 'PONG'});
    } else if (namespace == _nsReceiver && type == 'RECEIVER_STATUS') {
      _status.add(json);
      // Something else took over the TV after our page was up.
      if (_sessionId != null && _dashCastApp(json) == null) {
        final apps = (json['status'] as Map?)?['applications'];
        if (apps is List && apps.isNotEmpty) close();
      }
    } else if (namespace == _nsConnection && type == 'CLOSE' && fields[2] != 'receiver-0') {
      // The receiver app closed its side; the page may still be showing,
      // but nothing more can be sent to it.
    }
  }

  // ---- Protobuf (CastMessage) -----------------------------------------
  //
  // 1 protocol_version (enum, 0) · 2 source_id · 3 destination_id
  // 4 namespace · 5 payload_type (enum, 0 = string) · 6 payload_utf8

  Uint8List _encode(String namespace, String destination, String payload) {
    final out = BytesBuilder();
    void varint(int value) {
      while (value >= 0x80) {
        out.addByte((value & 0x7F) | 0x80);
        value >>= 7;
      }
      out.addByte(value);
    }

    void text(int field, String value) {
      final encoded = utf8.encode(value);
      varint((field << 3) | 2);
      varint(encoded.length);
      out.add(encoded);
    }

    varint(1 << 3);
    varint(0);
    text(2, _sender);
    text(3, destination);
    text(4, namespace);
    varint(5 << 3);
    varint(0);
    text(6, payload);
    return out.toBytes();
  }

  static Map<int, String> _decode(Uint8List data) {
    final fields = <int, String>{};
    var i = 0;
    int varint() {
      var result = 0, shift = 0;
      while (true) {
        final byte = data[i++];
        result |= (byte & 0x7F) << shift;
        if (byte & 0x80 == 0) return result;
        shift += 7;
      }
    }

    try {
      while (i < data.length) {
        final tag = varint();
        final field = tag >> 3;
        switch (tag & 7) {
          case 0:
            varint();
          case 2:
            final length = varint();
            if (field != 7) fields[field] = utf8.decode(data.sublist(i, i + length), allowMalformed: true);
            i += length;
          default:
            return fields;
        }
      }
    } catch (_) {}
    return fields;
  }
}
