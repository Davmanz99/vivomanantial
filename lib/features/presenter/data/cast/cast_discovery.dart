import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A Chromecast, Google TV or speaker group found on the network.
class CastDevice {
  const CastDevice({required this.id, required this.name, required this.host, this.port = 8009, this.model});

  final String id;
  final String name;
  final String host;
  final int port;
  final String? model;

  /// Audio-only devices (Nest speakers, groups) cannot show a screen.
  bool get hasScreen {
    final m = (model ?? '').toLowerCase();
    return !(m.contains('audio') ||
        m.contains('speaker') ||
        m.contains('google home') ||
        m.contains('nest mini') ||
        m.contains('group'));
  }
}

/// Finds Cast devices with a one-shot mDNS query for `_googlecast._tcp`.
///
/// Sent from an ordinary port rather than by joining the multicast group on
/// 5353: Windows' own mDNS responder holds that port, and devices answer a
/// query from any other port straight back to the sender ("legacy unicast").
class CastDiscovery {
  static const _service = '_googlecast._tcp.local';

  static Future<List<CastDevice>> scan({Duration timeout = const Duration(seconds: 3)}) async {
    final found = <String, CastDevice>{};
    final sockets = <RawDatagramSocket>[];
    final query = _query(_service);
    final group = InternetAddress('224.0.0.251');

    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    for (final interface in interfaces) {
      for (final address in interface.addresses) {
        if (address.isLoopback || address.address.startsWith('169.254.')) continue;
        try {
          final socket = await RawDatagramSocket.bind(address, 0);
          socket.multicastHops = 1;
          socket.listen((event) {
            if (event != RawSocketEvent.read) return;
            final datagram = socket.receive();
            if (datagram == null) return;
            for (final device in _parse(datagram.data, datagram.address.address)) {
              found[device.id] = device;
            }
          });
          sockets.add(socket);
        } catch (_) {
          // An adapter that cannot send (disconnected, VPN): skip it.
        }
      }
    }

    // Asked twice: a single UDP packet on a busy Wi-Fi is easily lost.
    for (var attempt = 0; attempt < 2; attempt++) {
      for (final socket in sockets) {
        try {
          socket.send(query, group, 5353);
        } catch (_) {}
      }
      await Future<void>.delayed(timeout ~/ 2);
    }

    for (final socket in sockets) {
      socket.close();
    }
    final devices = found.values.toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return devices;
  }

  static Uint8List _query(String name) {
    final bytes = BytesBuilder();
    bytes.add([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]); // id, flags, 1 question
    for (final label in name.split('.')) {
      final encoded = utf8.encode(label);
      bytes.addByte(encoded.length);
      bytes.add(encoded);
    }
    bytes.add([0, 0, 12, 0, 1]); // end of name, type PTR, class IN
    return bytes.toBytes();
  }

  static List<CastDevice> _parse(Uint8List data, String sender) {
    try {
      final reader = _DnsReader(data);
      reader.offset = 4;
      final questions = reader.u16();
      final records = reader.u16() + reader.u16() + reader.u16();
      for (var i = 0; i < questions; i++) {
        reader.name();
        reader.offset += 4;
      }

      final instances = <String>{};
      final txt = <String, Map<String, String>>{};
      final srv = <String, (int, String)>{};
      final hosts = <String, String>{};

      for (var i = 0; i < records; i++) {
        final owner = reader.name();
        final type = reader.u16();
        reader.offset += 6; // class, ttl
        final length = reader.u16();
        final end = reader.offset + length;
        switch (type) {
          case 12: // PTR
            final target = reader.name();
            if (owner.toLowerCase() == _service) instances.add(target);
          case 16: // TXT
            final values = <String, String>{};
            while (reader.offset < end) {
              final size = data[reader.offset++];
              final entry = utf8.decode(data.sublist(reader.offset, reader.offset + size), allowMalformed: true);
              reader.offset += size;
              final eq = entry.indexOf('=');
              if (eq > 0) values[entry.substring(0, eq)] = entry.substring(eq + 1);
            }
            txt[owner] = values;
          case 33: // SRV
            reader.offset += 4; // priority, weight
            final port = reader.u16();
            srv[owner] = (port, reader.name());
          case 1: // A
            if (length == 4) hosts[owner] = data.sublist(reader.offset, reader.offset + 4).join('.');
        }
        reader.offset = end;
      }

      final devices = <CastDevice>[];
      for (final instance in {...instances, ...txt.keys.where((key) => key.toLowerCase().endsWith(_service))}) {
        final values = txt[instance] ?? const {};
        final service = srv[instance];
        final host = (service != null ? hosts[service.$2] : null) ?? sender;
        devices.add(CastDevice(
          id: values['id'] ?? instance,
          name: values['fn'] ?? instance.split('.').first,
          model: values['md'],
          host: host,
          port: service?.$1 ?? 8009,
        ));
      }
      return devices;
    } catch (_) {
      return const [];
    }
  }
}

class _DnsReader {
  _DnsReader(this.data);

  final Uint8List data;
  int offset = 0;

  int u16() {
    final value = (data[offset] << 8) | data[offset + 1];
    offset += 2;
    return value;
  }

  /// A name, following compression pointers.
  String name() {
    final labels = <String>[];
    var position = offset;
    var jumped = false;
    for (var guard = 0; guard < 64; guard++) {
      final length = data[position];
      if (length == 0) {
        position++;
        break;
      }
      if (length & 0xC0 == 0xC0) {
        final pointer = ((length & 0x3F) << 8) | data[position + 1];
        if (!jumped) offset = position + 2;
        jumped = true;
        position = pointer;
        continue;
      }
      labels.add(utf8.decode(data.sublist(position + 1, position + 1 + length), allowMalformed: true));
      position += 1 + length;
    }
    if (!jumped) offset = position;
    return labels.join('.');
  }
}
