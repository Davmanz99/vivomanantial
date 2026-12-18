import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' show Color;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr/qr.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/cast/cast_discovery.dart';
import '../../data/cast/chromecast_session.dart';
import '../../data/cast_server.dart';
import '../../data/display_launcher.dart';
import '../../domain/presenter_models.dart';

const _unset = Object();

final _qrCache = <String, List<String>>{};

/// A QR code as rows of '1' (dark) and '0', for the projector page to draw:
/// it has no internet to fetch a QR library from.
List<String> _qrRows(String data) => _qrCache.putIfAbsent(data, () {
      final image = QrImage(QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M));
      return [
        for (var y = 0; y < image.moduleCount; y++)
          [for (var x = 0; x < image.moduleCount; x++) image.isDark(y, x) ? '1' : '0'].join(),
      ];
    });

class PresenterState {
  const PresenterState({
    this.openDeck,
    this.liveDeck,
    this.liveIndex,
    this.mode = OutputMode.logo,
    this.modeBeforeShare = OutputMode.live,
    this.theme = const StageTheme(
      id: 'noche',
      name: 'Noche',
      top: Color(0xFF101A3A),
      bottom: Color(0xFF04060F),
      text: Color(0xFFFFFFFF),
      accent: Color(0xFFE8C46A),
    ),
    this.scale = 1.0,
    this.customTheme,
    this.showJoinQr = false,
    this.showHeading = true,
    this.previewDeck,
    this.previewIndex,
    this.studioMode = true,
    this.fade = true,
    this.logoTitle = 'Vivo Manantial',
    this.logoSubtitle = 'Bienvenidos',
    this.notice,
    this.featuredCommentId,
    this.comments = const [],
    this.unreadComments = 0,
    this.audience = const CastAudience(),
    this.port,
    this.addresses = const [],
    this.sharing = false,
    this.outputOpen = false,
    this.error,
    this.castDevices = const [],
    this.scanning = false,
    this.casting = const {},
    this.connecting = const {},
  });

  /// What the centre of the console shows.
  final PresenterDeck? openDeck;

  /// What is on the screens now (may differ from [openDeck]: the operator
  /// can look ahead at the next hymn while a stanza of this one is up).
  final PresenterDeck? liveDeck;
  final int? liveIndex;

  final OutputMode mode;
  final OutputMode modeBeforeShare;
  final StageTheme theme;
  final double scale;

  /// "Mi estilo", once the operator has made one.
  final StageTheme? customTheme;

  /// A QR in a corner of every screen inviting the room to follow along and
  /// send comments from their phones.
  final bool showJoinQr;

  /// The styles to choose from: the built-in ones, then the operator's own.
  List<StageTheme> get themes => [...StageTheme.all, if (customTheme != null) customTheme!];
  final bool showHeading;

  /// What is cued to go on air next (the left monitor, as in OBS's studio
  /// mode). `null` when nothing is cued.
  final PresenterDeck? previewDeck;
  final int? previewIndex;

  /// On: a click cues a slide and "Transición" puts it on air. Off: a click
  /// puts it on air straight away.
  final bool studioMode;

  /// Cross-fade between slides; off cuts.
  final bool fade;
  final String logoTitle;
  final String logoSubtitle;
  final String? notice;
  final String? featuredCommentId;
  final List<AudienceComment> comments;
  final int unreadComments;
  final CastAudience audience;
  final int? port;
  final List<String> addresses;
  final bool sharing;
  final bool outputOpen;
  final String? error;

  /// Chromecasts and Google TVs found on the network.
  final List<CastDevice> castDevices;
  final bool scanning;

  /// Ids of the devices showing the output now, and of those being started.
  final Set<String> casting;
  final Set<String> connecting;

  PresenterSlide? get liveSlide {
    final deck = liveDeck, index = liveIndex;
    if (deck == null || index == null || index < 0 || index >= deck.slides.length) return null;
    return deck.slides[index];
  }

  PresenterSlide? get previewSlide {
    final deck = previewDeck, index = previewIndex;
    if (deck == null || index == null || index < 0 || index >= deck.slides.length) return null;
    return deck.slides[index];
  }

  AudienceComment? get featuredComment {
    for (final comment in comments) {
      if (comment.id == featuredCommentId) return comment;
    }
    return null;
  }

  String? get lanHost => addresses.isEmpty ? null : addresses.first;
  String? get screenUrl => port == null ? null : 'http://${lanHost ?? '127.0.0.1'}:$port/';
  String? get followUrl => port == null ? null : 'http://${lanHost ?? '127.0.0.1'}:$port/seguir';

  PresenterState copyWith({
    Object? openDeck = _unset,
    Object? liveDeck = _unset,
    Object? liveIndex = _unset,
    OutputMode? mode,
    OutputMode? modeBeforeShare,
    StageTheme? theme,
    double? scale,
    Object? customTheme = _unset,
    bool? showJoinQr,
    bool? showHeading,
    Object? previewDeck = _unset,
    Object? previewIndex = _unset,
    bool? studioMode,
    bool? fade,
    String? logoTitle,
    String? logoSubtitle,
    Object? notice = _unset,
    Object? featuredCommentId = _unset,
    List<AudienceComment>? comments,
    int? unreadComments,
    CastAudience? audience,
    Object? port = _unset,
    List<String>? addresses,
    bool? sharing,
    bool? outputOpen,
    Object? error = _unset,
    List<CastDevice>? castDevices,
    bool? scanning,
    Set<String>? casting,
    Set<String>? connecting,
  }) {
    return PresenterState(
      openDeck: identical(openDeck, _unset) ? this.openDeck : openDeck as PresenterDeck?,
      liveDeck: identical(liveDeck, _unset) ? this.liveDeck : liveDeck as PresenterDeck?,
      liveIndex: identical(liveIndex, _unset) ? this.liveIndex : liveIndex as int?,
      mode: mode ?? this.mode,
      modeBeforeShare: modeBeforeShare ?? this.modeBeforeShare,
      theme: theme ?? this.theme,
      scale: scale ?? this.scale,
      customTheme: identical(customTheme, _unset) ? this.customTheme : customTheme as StageTheme?,
      showJoinQr: showJoinQr ?? this.showJoinQr,
      showHeading: showHeading ?? this.showHeading,
      previewDeck: identical(previewDeck, _unset) ? this.previewDeck : previewDeck as PresenterDeck?,
      previewIndex: identical(previewIndex, _unset) ? this.previewIndex : previewIndex as int?,
      studioMode: studioMode ?? this.studioMode,
      fade: fade ?? this.fade,
      logoTitle: logoTitle ?? this.logoTitle,
      logoSubtitle: logoSubtitle ?? this.logoSubtitle,
      notice: identical(notice, _unset) ? this.notice : notice as String?,
      featuredCommentId: identical(featuredCommentId, _unset) ? this.featuredCommentId : featuredCommentId as String?,
      comments: comments ?? this.comments,
      unreadComments: unreadComments ?? this.unreadComments,
      audience: audience ?? this.audience,
      port: identical(port, _unset) ? this.port : port as int?,
      addresses: addresses ?? this.addresses,
      sharing: sharing ?? this.sharing,
      outputOpen: outputOpen ?? this.outputOpen,
      error: identical(error, _unset) ? this.error : error as String?,
      castDevices: castDevices ?? this.castDevices,
      scanning: scanning ?? this.scanning,
      casting: casting ?? this.casting,
      connecting: connecting ?? this.connecting,
    );
  }

  /// What every screen receives.
  Map<String, dynamic> toOutputJson() => {
        'mode': mode.name,
        'slide': liveSlide?.toJson(),
        'theme': theme.toJson(),
        'scale': scale,
        if (showJoinQr && followUrl != null) 'join': {'url': followUrl, 'qr': _qrRows(followUrl!)},
        'fade': fade,
        'showHeading': showHeading,
        'logo': {'title': logoTitle, 'subtitle': logoSubtitle},
        'notice': notice,
        if (featuredComment case final comment?) 'comment': {'name': comment.name, 'text': comment.text},
      };
}

final presenterProvider = NotifierProvider<PresenterController, PresenterState>(PresenterController.new);

/// Runs the projection: the live slide, what is laid over it, the screens
/// connected, and the comments coming in.
///
/// Kept alive for the whole run of the app once started, so stepping away
/// from the console to look something up never drops the projector.
class PresenterController extends Notifier<PresenterState> {
  final _server = CastServer();
  final _launcher = DisplayLauncher();
  final _subscriptions = <StreamSubscription<dynamic>>[];
  final _sessions = <String, ChromecastSession>{};
  bool _starting = false;

  static const _themeKey = 'presenter_theme';
  static const _scaleKey = 'presenter_scale';
  static const _customThemeKey = 'presenter_custom_theme';
  static const _joinQrKey = 'presenter_join_qr';
  static const _headingKey = 'presenter_show_heading';
  static const _studioKey = 'presenter_studio_mode';
  static const _fadeKey = 'presenter_fade';
  static const _logoTitleKey = 'presenter_logo_title';
  static const _logoSubtitleKey = 'presenter_logo_subtitle';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  PresenterState build() {
    ref.onDispose(() {
      for (final subscription in _subscriptions) {
        subscription.cancel();
      }
      for (final session in _sessions.values) {
        session.close();
      }
      _server.dispose();
      _launcher.dispose();
    });
    final prefs = ref.read(sharedPreferencesProvider);
    StageTheme? custom;
    try {
      final raw = prefs.getString(_customThemeKey);
      custom = raw == null ? null : StageTheme.fromPrefs(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {}
    return PresenterState(
      theme: prefs.getString(_themeKey) == StageTheme.customId && custom != null
          ? custom
          : StageTheme.byId(prefs.getString(_themeKey)),
      customTheme: custom,
      showJoinQr: prefs.getBool(_joinQrKey) ?? false,
      scale: prefs.getDouble(_scaleKey) ?? 1.0,
      showHeading: prefs.getBool(_headingKey) ?? true,
      studioMode: prefs.getBool(_studioKey) ?? true,
      fade: prefs.getBool(_fadeKey) ?? true,
      logoTitle: prefs.getString(_logoTitleKey) ?? 'Vivo Manantial',
      logoSubtitle: prefs.getString(_logoSubtitleKey) ?? 'Bienvenidos',
    );
  }

  void _set(PresenterState next) {
    state = next;
    _server.publish(next.toOutputJson());
  }

  Future<void> start() async {
    if (_server.isRunning || _starting) return;
    _starting = true;
    try {
      await _server.start();
      _subscriptions
        ..add(_server.comments.listen(_onComment))
        ..add(_server.audience.listen((audience) => state = state.copyWith(audience: audience)))
        ..add(_server.shareEvents.listen(_onShare));
      final addresses = await CastServer.lanAddresses();
      _set(state.copyWith(port: _server.port, addresses: addresses, error: null));
    } catch (error) {
      state = state.copyWith(error: 'No se pudo iniciar la transmisión: $error');
    } finally {
      _starting = false;
    }
  }

  // ---- Slides ---------------------------------------------------------

  /// Opens a deck in the centre; in studio mode its first slide is cued.
  void open(PresenterDeck deck) {
    final cueIt = state.studioMode && state.liveDeck?.id != deck.id;
    state = state.copyWith(
      openDeck: deck,
      previewDeck: cueIt ? deck : state.previewDeck,
      previewIndex: cueIt ? 0 : state.previewIndex,
    );
  }

  /// A point of the order of service, picked during the service: its first
  /// slide goes straight to the screens and the next one is cued. Picking the
  /// one already live only opens it, so a second click never restarts a
  /// hymn halfway through.
  void present(PresenterDeck deck) {
    if (state.liveDeck?.id == deck.id) {
      open(deck);
      return;
    }
    state = state.copyWith(openDeck: deck);
    show(deck, 0);
  }

  /// Puts a slide in the preview monitor without touching the screens.
  void cue(PresenterDeck deck, int index) {
    if (index < 0 || index >= deck.slides.length) return;
    state = state.copyWith(openDeck: deck, previewDeck: deck, previewIndex: index);
  }

  /// The slide or click in the grid: cues it in studio mode, airs it
  /// otherwise.
  void select(PresenterDeck deck, int index) => state.studioMode ? cue(deck, index) : show(deck, index);

  /// "Transición": what is in preview goes on air.
  void take() {
    final deck = state.previewDeck, index = state.previewIndex;
    if (deck == null || index == null) {
      if (state.mode != OutputMode.live) setMode(OutputMode.live);
      return;
    }
    show(deck, index);
  }

  void setStudioMode(bool on) {
    _prefs.setBool(_studioKey, on);
    state = state.copyWith(studioMode: on);
  }

  void setFade(bool on) {
    _prefs.setBool(_fadeKey, on);
    _set(state.copyWith(fade: on));
  }

  /// What should be cued once slide [index] of [deck] is on air: the next
  /// one, or past the end, the first of the deck open in the centre.
  (PresenterDeck?, int?) _following(PresenterDeck deck, int index) {
    if (index + 1 < deck.slides.length) return (deck, index + 1);
    final open = state.openDeck;
    if (open != null && open.id != deck.id && open.slides.isNotEmpty) return (open, 0);
    return (null, null);
  }

  void show(PresenterDeck deck, int index) {
    if (index < 0 || index >= deck.slides.length) return;
    // Putting text up while sharing ends the share: the capture window is
    // closed, and the screens drop the picture.
    if (state.mode == OutputMode.screen) _launcher.closeSender();
    final (nextDeck, nextIndex) = _following(deck, index);
    _set(state.copyWith(
      openDeck: state.openDeck?.id == deck.id || state.openDeck == null ? deck : state.openDeck,
      liveDeck: deck,
      liveIndex: index,
      mode: OutputMode.live,
      sharing: false,
      previewDeck: nextDeck,
      previewIndex: nextIndex,
    ));
  }

  /// One slide forward, the way a clicker would: back to the text after a
  /// black or logo screen, then on through the deck, and from its last slide
  /// into what is cued.
  void next() {
    final live = state.liveDeck;
    if (state.mode != OutputMode.live && live != null && state.liveSlide != null) {
      setMode(OutputMode.live);
      return;
    }
    if (live != null) {
      final index = state.liveIndex ?? -1;
      if (index + 1 < live.slides.length) {
        show(live, index + 1);
        return;
      }
    }
    take();
  }

  void previous() {
    final live = state.liveDeck;
    if (live == null) return;
    if (state.mode != OutputMode.live) {
      setMode(OutputMode.live);
      return;
    }
    show(live, (state.liveIndex ?? 1) - 1);
  }

  /// Jumps to the chorus of whatever hymn is live (or open).
  void chorus() {
    final deck = state.liveDeck ?? state.openDeck;
    final index = deck?.chorusIndex;
    if (deck != null && index != null) show(deck, index);
  }

  /// Switches what the screens show. Pressing the active mode again goes
  /// back to the live slide — the way a "black" key on a clicker behaves.
  void setMode(OutputMode mode) {
    if (mode == OutputMode.screen) {
      startShare();
      return;
    }
    if (state.mode == OutputMode.screen && mode != OutputMode.screen) {
      _launcher.closeSender();
    }
    final next = state.mode == mode && mode != OutputMode.live ? OutputMode.live : mode;
    _set(state.copyWith(mode: next, sharing: next == OutputMode.screen ? state.sharing : false));
  }

  // ---- Look -----------------------------------------------------------

  void setTheme(StageTheme theme) {
    _prefs.setString(_themeKey, theme.id);
    _set(state.copyWith(theme: theme));
  }

  /// Saves "Mi estilo" and puts it on the screens.
  void saveCustomTheme(StageTheme theme) {
    final custom = theme.copyWith(id: StageTheme.customId, name: 'Mi estilo');
    _prefs.setString(_customThemeKey, jsonEncode(custom.toPrefs()));
    _prefs.setString(_themeKey, custom.id);
    _set(state.copyWith(customTheme: custom, theme: custom));
  }

  void setShowJoinQr(bool show) {
    _prefs.setBool(_joinQrKey, show);
    _set(state.copyWith(showJoinQr: show));
  }

  static const minScale = 0.5;
  static const maxScale = 2.0;

  void setScale(double scale) {
    final clamped = scale.clamp(minScale, maxScale).toDouble();
    _prefs.setDouble(_scaleKey, clamped);
    _set(state.copyWith(scale: clamped));
  }

  void setShowHeading(bool show) {
    _prefs.setBool(_headingKey, show);
    _set(state.copyWith(showHeading: show));
  }

  void setLogo({String? title, String? subtitle}) {
    if (title != null) _prefs.setString(_logoTitleKey, title);
    if (subtitle != null) _prefs.setString(_logoSubtitleKey, subtitle);
    _set(state.copyWith(logoTitle: title, logoSubtitle: subtitle));
  }

  // ---- Overlays and comments -----------------------------------------

  void setNotice(String? text) {
    final trimmed = text?.trim();
    _set(state.copyWith(notice: trimmed == null || trimmed.isEmpty ? null : trimmed));
  }

  void _onComment(AudienceComment comment) {
    state = state.copyWith(
      comments: [comment, ...state.comments].take(200).toList(),
      unreadComments: state.unreadComments + 1,
    );
  }

  void markCommentsRead() => state = state.copyWith(unreadComments: 0);

  void toggleFeatured(AudienceComment comment) {
    _set(state.copyWith(featuredCommentId: state.featuredCommentId == comment.id ? null : comment.id));
  }

  void removeComment(AudienceComment comment) {
    _set(state.copyWith(
      comments: state.comments.where((other) => other.id != comment.id).toList(),
      featuredCommentId: state.featuredCommentId == comment.id ? null : state.featuredCommentId,
    ));
  }

  // ---- Screens --------------------------------------------------------

  Future<List<DisplayInfo>> displays() => DisplayLauncher.displays();

  Future<bool> openOutput(DisplayInfo? display) async {
    await start();
    final port = state.port;
    if (port == null) return false;
    // The projector on this computer goes through loopback: it keeps working
    // when the Wi-Fi drops, and its sound stays muted during a share.
    final opened = await _launcher.openOutput('http://127.0.0.1:$port/', display);
    state = state.copyWith(outputOpen: _launcher.outputOpen);
    return opened;
  }

  Future<void> closeOutput() async {
    await _launcher.closeOutput();
    state = state.copyWith(outputOpen: false);
  }

  Future<void> startShare() async {
    await start();
    final port = state.port;
    if (port == null) return;
    await _launcher.openSender('http://localhost:$port/compartir');
  }

  Future<void> stopShare() async {
    await _launcher.closeSender();
    _onShare(false);
  }

  // ---- Chromecast ----------------------------------------------------

  Future<void> scanCastDevices() async {
    if (state.scanning) return;
    state = state.copyWith(scanning: true);
    try {
      final found = await CastDiscovery.scan();
      // Keep the ones being cast to even if this scan missed them.
      final kept = state.castDevices
          .where((device) => state.casting.contains(device.id) && !found.any((other) => other.id == device.id));
      state = state.copyWith(castDevices: [...found, ...kept], scanning: false);
    } catch (_) {
      state = state.copyWith(scanning: false);
    }
  }

  /// The address of this computer that [device] can reach: the one on its
  /// own subnet, when there are several adapters.
  String _addressFor(CastDevice device) {
    final prefix = device.host.substring(0, device.host.lastIndexOf('.') + 1);
    return state.addresses.firstWhere((ip) => ip.startsWith(prefix), orElse: () => state.lanHost ?? '127.0.0.1');
  }

  /// Puts the output on a Chromecast. Returns an error message, or `null`.
  Future<String?> castTo(CastDevice device) async {
    await start();
    final port = state.port;
    if (port == null) return 'La transmisión no está iniciada.';
    if (state.addresses.isEmpty) return 'Este equipo no está conectado a ninguna red.';
    await _sessions.remove(device.id)?.close();

    state = state.copyWith(connecting: {...state.connecting, device.id});
    final session = ChromecastSession(device);
    try {
      await session.cast('http://${_addressFor(device)}:$port/');
      // The TV was told to open the page; make sure it really did. When it
      // can't reach this computer it shows an error page and never connects
      // — almost always Windows' firewall blocking the app.
      // Polled rather than awaited as an event: the TV may already be
      // connected from an earlier cast, or reconnect before anyone listens.
      var reached = false;
      for (var waited = 0; waited < 25000 && !reached; waited += 500) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        reached = _server.screenAddresses.contains(device.host);
      }
      if (!reached) {
        await session.stop();
        state = state.copyWith(connecting: {...state.connecting}..remove(device.id));
        return '${device.name} recibió la orden pero no pudo abrir la pantalla: '
            'el firewall de Windows está bloqueando la app. Abre “Firewall de Windows Defender › '
            'Permitir una aplicación”, marca “vivo_manantial” en Privada (y Pública si tu Wi-Fi '
            'figura como pública) y vuelve a intentarlo.';
      }
      _sessions[device.id] = session;
      state = state.copyWith(
        casting: {...state.casting, device.id},
        connecting: {...state.connecting}..remove(device.id),
      );
      unawaited(session.closed.then((_) {
        if (_sessions[device.id] != session) return;
        _sessions.remove(device.id);
        state = state.copyWith(casting: {...state.casting}..remove(device.id));
      }));
      return null;
    } catch (error) {
      await session.close();
      state = state.copyWith(connecting: {...state.connecting}..remove(device.id));
      return 'No se pudo transmitir a ${device.name}. Comprueba que está encendido y en la misma red.';
    }
  }

  Future<void> stopCast(CastDevice device) async {
    final session = _sessions.remove(device.id);
    state = state.copyWith(casting: {...state.casting}..remove(device.id));
    await session?.stop();
  }

  void _onShare(bool started) {
    if (started) {
      _set(state.copyWith(
        sharing: true,
        modeBeforeShare: state.mode == OutputMode.screen ? state.modeBeforeShare : state.mode,
        mode: OutputMode.screen,
      ));
    } else if (state.sharing || state.mode == OutputMode.screen) {
      _set(state.copyWith(
        sharing: false,
        mode: state.mode == OutputMode.screen ? state.modeBeforeShare : state.mode,
      ));
    }
  }
}
