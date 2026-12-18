import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/presenter_models.dart';
import 'cast_pages.dart';

/// Who is on the other end of an event stream.
enum CastRole {
  /// A projector, a TV, a Chromecast tab: shows the output full screen.
  screen,

  /// Someone in the room following along on their phone.
  follower,

  /// The browser window capturing the operator's screen.
  sender,
}

class _Client {
  _Client(this.id, this.role, this.response, this.loopback, this.address) {
    // Everything goes through one queue bound to the response: writing to
    // an HttpResponse while a flush is pending throws, and a slide change
    // and a keep-alive ping can easily land together.
    response.addStream(_out.stream).catchError((_) {}).whenComplete(() => closed = true);
  }

  final String id;
  final CastRole role;
  final HttpResponse response;
  final bool loopback;

  /// The device's IP, to tell which TV a screen is.
  final String address;
  final _out = StreamController<List<int>>();
  bool closed = false;

  void write(String raw) {
    if (closed || _out.isClosed) return;
    _out.add(utf8.encode(raw));
  }

  void send(String event, String data) => write('event: $event\ndata: $data\n\n');

  Future<void> close() async {
    closed = true;
    if (!_out.isClosed) await _out.close();
    try {
      await response.close();
    } catch (_) {}
  }
}

/// How many of each kind of client are connected.
class CastAudience {
  const CastAudience({
    this.screens = 0,
    this.followers = 0,
    this.senderReady = false,
    this.screenAddresses = const {},
  });

  final int screens;
  final int followers;
  final bool senderReady;

  /// Where the connected screens are, so a Chromecast can be confirmed as
  /// actually showing the page rather than just told to.
  final Set<String> screenAddresses;
}

/// The local server that turns this computer into a caster.
///
/// Plain HTTP on the local network, no cloud involved: it works in a church
/// with a router and no internet, which is most of them on a bad Sunday.
/// Every screen — the projector on the second monitor, a smart TV's browser,
/// a Chromecast fed from a Chrome tab, the phones in the pews — opens a page
/// here and gets every change pushed over Server-Sent Events.
///
/// Screen sharing goes peer to peer with WebRTC; this server only passes the
/// offers and answers between the capturing window and each screen.
class CastServer {
  CastServer();

  static const preferredPort = 8787;

  HttpServer? _server;
  final _clients = <_Client>[];
  final _comments = StreamController<AudienceComment>.broadcast();
  final _audience = StreamController<CastAudience>.broadcast();
  final _shareEvents = StreamController<bool>.broadcast();
  final _lastCommentByAddress = <String, DateTime>{};
  Timer? _keepAlive;
  String _state = '{}';
  int _nextId = 0;

  /// Changes every time the app starts. A screen that sees it change knows
  /// the app was restarted — possibly updated — and reloads, so a TV left
  /// on overnight never keeps running an old copy of the page.
  final _boot = DateTime.now().microsecondsSinceEpoch.toString();

  int? get port => _server?.port;

  /// Where the screens connected right now are.
  Set<String> get screenAddresses => {
        for (final client in _clients)
          if (client.role == CastRole.screen && !client.closed) client.address,
      };
  bool get isRunning => _server != null;

  Stream<AudienceComment> get comments => _comments.stream;
  Stream<CastAudience> get audience => _audience.stream;

  /// `true` when the operator started sharing their screen from the capture
  /// window, `false` when it stopped (by the button or by closing it).
  Stream<bool> get shareEvents => _shareEvents.stream;

  Future<void> start() async {
    if (_server != null) return;
    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, preferredPort, shared: false);
    } on SocketException {
      // Something else has the usual port (a second copy of the app): any
      // free one will do, the console shows whichever was taken.
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    server.autoCompress = false;
    _server = server;
    server.listen(_handle, onError: (_) {});
    _keepAlive = Timer.periodic(const Duration(seconds: 15), (_) {
      for (final client in _clients) {
        client.write(': ping\n\n');
      }
      _prune();
    });
  }

  Future<void> stop() async {
    _keepAlive?.cancel();
    _keepAlive = null;
    for (final client in _clients) {
      unawaited(client.close());
    }
    _clients.clear();
    await _server?.close(force: true);
    _server = null;
    _emitAudience();
  }

  /// Sends the whole output state to every screen and follower. The whole
  /// state rather than a diff, so a screen that reconnects mid-service is
  /// right from its first message.
  void publish(Map<String, dynamic> state) {
    _state = jsonEncode(state);
    for (final client in _clients) {
      if (client.role != CastRole.sender) client.send('estado', _state);
    }
  }

  /// The addresses others on the network can reach this computer at, LAN
  /// ranges first. Virtual adapters (VPNs, Hyper-V, WSL) come last.
  static Future<List<String>> lanAddresses() async {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    final scored = <(int, String)>[];
    for (final interface in interfaces) {
      final name = interface.name.toLowerCase();
      final virtual = name.contains('vethernet') ||
          name.contains('virtual') ||
          name.contains('vmware') ||
          name.contains('wsl') ||
          name.contains('loopback');
      for (final address in interface.addresses) {
        final ip = address.address;
        if (address.isLoopback || ip.startsWith('169.254.')) continue;
        var score = ip.startsWith('192.168.')
            ? 0
            : ip.startsWith('10.')
                ? 1
                : 2;
        if (virtual) score += 10;
        scored.add((score, ip));
      }
    }
    scored.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final entry in scored) entry.$2];
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    final path = request.uri.path;
    final loopback = request.connectionInfo?.remoteAddress.isLoopback ?? false;

    try {
      if (request.method == 'GET' && (path == '/' || path == '/pantalla')) {
        return _html(response, outputPageHtml);
      }
      if (request.method == 'GET' && path == '/seguir') {
        return _html(response, followPageHtml);
      }
      if (request.method == 'GET' && path == '/compartir') {
        // Only from this computer: the capture window decides what the whole
        // room sees, and nobody on the Wi-Fi should be able to open one.
        if (!loopback) return _status(response, HttpStatus.forbidden);
        return _html(response, senderPageHtml);
      }
      if (request.method == 'GET' && path == '/eventos') {
        return _openStream(request, loopback);
      }
      if (request.method == 'POST' && path == '/comentario') {
        return _receiveComment(request);
      }
      if (request.method == 'POST' && path == '/rtc') {
        return _relay(request, loopback);
      }
      return _status(response, HttpStatus.notFound);
    } catch (_) {
      try {
        response.statusCode = HttpStatus.internalServerError;
        await response.close();
      } catch (_) {}
    }
  }

  Future<void> _html(HttpResponse response, String html) async {
    response.headers.contentType = ContentType.html;
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    response.write(html);
    await response.close();
  }

  Future<void> _status(HttpResponse response, int status) async {
    response.statusCode = status;
    await response.close();
  }

  Future<void> _openStream(HttpRequest request, bool loopback) async {
    final roleName = request.uri.queryParameters['rol'];
    final role = switch (roleName) {
      'seguir' => CastRole.follower,
      'emisor' => CastRole.sender,
      _ => CastRole.screen,
    };
    if (role == CastRole.sender && !loopback) {
      return _status(request.response, HttpStatus.forbidden);
    }

    final response = request.response;
    response.bufferOutput = false;
    response.headers.contentType = ContentType('text', 'event-stream', charset: 'utf-8');
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
    response.headers.set('X-Accel-Buffering', 'no');

    final client = _Client(
      'c${_nextId++}',
      role,
      response,
      loopback,
      request.connectionInfo?.remoteAddress.address ?? '',
    );
    _clients.add(client);
    client.write('retry: 2000\n\n');
    client.send('hola', jsonEncode({'id': client.id, 'boot': _boot}));

    if (role == CastRole.sender) {
      // Every screen already open is told a capture window is back, so the
      // ones showing the shared screen ask it for the picture again.
      for (final other in _clients) {
        if (other.role != CastRole.sender) other.send('rtc', jsonEncode({'type': 'sender-ready'}));
      }
    } else {
      client.send('estado', _state);
    }

    _emitAudience();
    // Resolves when the browser goes away.
    unawaited(response.done.catchError((_) {}).whenComplete(() {
      unawaited(client.close());
      _prune();
    }));
  }

  void _prune() {
    final droppedSender = _clients.any((client) => client.role == CastRole.sender && client.closed);
    final before = _clients.length;
    _clients.removeWhere((client) => client.closed);
    if (_clients.length != before) _emitAudience();
    // The capture window was closed without pressing "Dejar de compartir":
    // the screens must not be left waiting on a picture that will not come.
    if (droppedSender && !_clients.any((client) => client.role == CastRole.sender) && !_shareEvents.isClosed) {
      _shareEvents.add(false);
    }
  }

  void _emitAudience() {
    if (_audience.isClosed) return;
    _audience.add(CastAudience(
      screens: _clients.where((client) => client.role == CastRole.screen).length,
      followers: _clients.where((client) => client.role == CastRole.follower).length,
      senderReady: _clients.any((client) => client.role == CastRole.sender),
      screenAddresses: {
        for (final client in _clients)
          if (client.role == CastRole.screen) client.address,
      },
    ));
  }

  Future<Map<String, dynamic>?> _readJson(HttpRequest request, {int maxBytes = 64 * 1024}) async {
    final bytes = <int>[];
    await for (final chunk in request) {
      bytes.addAll(chunk);
      if (bytes.length > maxBytes) return null;
    }
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _receiveComment(HttpRequest request) async {
    final body = await _readJson(request, maxBytes: 4096);
    final address = request.connectionInfo?.remoteAddress.address ?? '?';
    final response = request.response;

    final text = (body?['texto'] as String? ?? '').trim();
    final name = (body?['nombre'] as String? ?? '').trim();
    if (text.isEmpty) return _status(response, HttpStatus.badRequest);

    // One comment every few seconds per phone: enough for anyone writing by
    // hand, not enough for a script to flood the operator.
    final now = DateTime.now();
    final last = _lastCommentByAddress[address];
    if (last != null && now.difference(last) < const Duration(seconds: 4)) {
      return _status(response, HttpStatus.tooManyRequests);
    }
    _lastCommentByAddress[address] = now;

    _comments.add(AudienceComment(
      id: '${now.microsecondsSinceEpoch}',
      name: name.isEmpty ? 'Anónimo' : _clip(name, 40),
      text: _clip(text, 280),
      at: now,
    ));
    response.statusCode = HttpStatus.noContent;
    await response.close();
  }

  static String _clip(String value, int max) => value.length <= max ? value : '${value.substring(0, max - 1)}…';

  /// Passes WebRTC signalling between the capture window and the screens.
  Future<void> _relay(HttpRequest request, bool loopback) async {
    final message = await _readJson(request);
    final response = request.response;
    if (message == null) return _status(response, HttpStatus.badRequest);

    final type = message['type'];
    switch (type) {
      case 'started' || 'stopped':
        if (!loopback) return _status(response, HttpStatus.forbidden);
        _shareEvents.add(type == 'started');
        if (type == 'stopped') {
          for (final client in _clients) {
            if (client.role != CastRole.sender) client.send('rtc', jsonEncode({'type': 'stopped'}));
          }
        }
      case 'join' || 'answer' || 'ice-viewer':
        // From a screen to the capture window.
        for (final client in _clients) {
          if (client.role == CastRole.sender) client.send('rtc', jsonEncode(message));
        }
      case 'offer' || 'ice-sender':
        if (!loopback) return _status(response, HttpStatus.forbidden);
        final to = message['to'];
        for (final client in _clients) {
          if (client.id == to) client.send('rtc', jsonEncode(message));
        }
      default:
        return _status(response, HttpStatus.badRequest);
    }
    response.statusCode = HttpStatus.noContent;
    await response.close();
  }

  Future<void> dispose() async {
    await stop();
    await _comments.close();
    await _audience.close();
    await _shareEvents.close();
  }
}
