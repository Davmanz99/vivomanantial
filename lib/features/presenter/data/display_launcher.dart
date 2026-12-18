import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

/// A monitor attached to this computer (a projector or a TV on HDMI, or a
/// wireless display connected with Win+K, which Windows treats the same).
class DisplayInfo {
  const DisplayInfo({
    required this.index,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.primary,
  });

  final int index;
  final int x;
  final int y;
  final int width;
  final int height;
  final bool primary;

  String get label => 'Pantalla ${index + 1}${primary ? ' (principal)' : ''} · $width×$height';
}

/// Opens the projector output full screen on a chosen monitor, and the
/// screen-capture window.
///
/// Both are browser windows rather than Flutter windows: the output is the
/// very same page a TV or a Chromecast shows, so what the operator sees on
/// the second monitor is exactly what every other screen gets, and the
/// browser brings screen capture and WebRTC with it.
class DisplayLauncher {
  Process? _output;
  Process? _sender;

  bool get outputOpen => _output != null;

  /// The monitors, by asking Windows itself. Empty elsewhere.
  static Future<List<DisplayInfo>> displays() async {
    if (!Platform.isWindows) return const [];
    try {
      final result = await Process.run('powershell', [
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        r'Add-Type -AssemblyName System.Windows.Forms; '
            r'[System.Windows.Forms.Screen]::AllScreens | ForEach-Object { '
            r'"$($_.Bounds.X),$($_.Bounds.Y),$($_.Bounds.Width),$($_.Bounds.Height),$($_.Primary)" }',
      ]);
      final displays = <DisplayInfo>[];
      for (final line in (result.stdout as String).split(RegExp(r'\r?\n'))) {
        final parts = line.trim().split(',');
        if (parts.length != 5) continue;
        final numbers = parts.take(4).map(int.tryParse).toList();
        if (numbers.contains(null)) continue;
        displays.add(DisplayInfo(
          index: displays.length,
          x: numbers[0]!,
          y: numbers[1]!,
          width: numbers[2]!,
          height: numbers[3]!,
          primary: parts[4].toLowerCase() == 'true',
        ));
      }
      return displays;
    } catch (_) {
      return const [];
    }
  }

  static String? _browser() {
    final candidates = <String>[
      for (final root in [
        Platform.environment['ProgramFiles(x86)'],
        Platform.environment['ProgramFiles'],
        Platform.environment['LOCALAPPDATA'],
      ])
        if (root != null) ...[
          '$root\\Microsoft\\Edge\\Application\\msedge.exe',
          '$root\\Google\\Chrome\\Application\\chrome.exe',
        ],
    ];
    for (final path in candidates) {
      if (File(path).existsSync()) return path;
    }
    return null;
  }

  /// Its own profile, so the window opens with these flags even when the
  /// operator already has the browser open (an existing browser would take
  /// the URL into a normal tab and ignore them).
  static String _profile(String name) => '${Directory.systemTemp.path}${Platform.pathSeparator}vivo_manantial_$name';

  static const _quiet = [
    '--no-first-run',
    '--no-default-browser-check',
    '--disable-features=Translate,msEdgeSidebarV2',
    '--autoplay-policy=no-user-gesture-required',
  ];

  /// Puts the output on [display], full screen. Returns `false` if no
  /// browser could be found, after opening the page normally instead.
  Future<bool> openOutput(String url, DisplayInfo? display) async {
    await closeOutput();
    final browser = Platform.isWindows ? _browser() : null;
    if (browser == null) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return false;
    }
    final position = display == null
        ? <String>[]
        : [
            // Somewhere inside the monitor; kiosk mode then fills that one.
            '--window-position=${display.x + display.width ~/ 4},${display.y + display.height ~/ 4}',
            '--window-size=${display.width ~/ 2},${display.height ~/ 2}',
          ];
    _output = await Process.start(browser, [
      '--user-data-dir=${_profile('proyector')}',
      ..._quiet,
      ...position,
      '--kiosk',
      url,
    ]);
    _output!.exitCode.then((_) => _output = null);
    return true;
  }

  Future<void> closeOutput() async {
    _output?.kill();
    _output = null;
  }

  /// Opens the small window where the operator picks what to share.
  Future<void> openSender(String url) async {
    _sender?.kill();
    final browser = Platform.isWindows ? _browser() : null;
    if (browser == null) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }
    _sender = await Process.start(browser, [
      '--user-data-dir=${_profile('emisor')}',
      ..._quiet,
      '--window-size=520,620',
      '--app=$url',
    ]);
    _sender!.exitCode.then((_) => _sender = null);
  }

  Future<void> closeSender() async {
    _sender?.kill();
    _sender = null;
  }

  Future<void> dispose() async {
    await closeOutput();
    await closeSender();
  }
}
