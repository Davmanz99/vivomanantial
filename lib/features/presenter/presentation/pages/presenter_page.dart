import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../hymnal/presentation/providers/hymn_providers.dart';
import '../../../service/domain/entities/service_item.dart';
import '../../../service/presentation/pages/service_order_page.dart';
import '../../../service/presentation/providers/service_order_providers.dart';
import '../../data/cast/cast_discovery.dart';
import '../../data/display_launcher.dart';
import '../../domain/deck_builders.dart';
import '../../domain/presenter_models.dart';
import '../providers/presenter_controller.dart';
import '../widgets/bible_library.dart';
import '../widgets/slide_canvas.dart';

/// Whether this build can run the projection console: it needs a local
/// server and a browser to put the output on a second screen.
bool get presenterSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

/// Every list of the console shows its scrollbar, which can be grabbed.
///
/// A finger, a pen or a touchpad drags a list (on Windows a two-finger
/// touchpad scroll arrives as a pan, not as wheel steps: left out, the
/// touchpad could not scroll at all). A mouse does not: it scrolls with its
/// wheel, and a slightly shaky click must stay a click.
class _ConsoleScrollBehavior extends MaterialScrollBehavior {
  const _ConsoleScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        PointerDeviceKind.trackpad,
      };

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    if (details.direction == AxisDirection.left || details.direction == AxisDirection.right) {
      return child;
    }
    return Scrollbar(controller: details.controller, thumbVisibility: true, interactive: true, child: child);
  }
}

/// The projection console: hymns, passages and the order of service put on
/// the projector, every TV and every phone in the room at once.
class PresenterPage extends ConsumerStatefulWidget {
  const PresenterPage({super.key});

  static const route = '/proyeccion';

  @override
  ConsumerState<PresenterPage> createState() => _PresenterPageState();
}

class _PresenterPageState extends ConsumerState<PresenterPage> {
  final _focus = FocusNode(debugLabel: 'presenter');

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(presenterProvider.notifier).start());
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// Keys that work like a presentation clicker. Ignored while typing, so a
  /// "b" in a search box doesn't black out the room.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final typing = FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<EditableTextState>() != null;
    if (typing) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        FocusManager.instance.primaryFocus?.unfocus();
        _focus.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final controller = ref.read(presenterProvider.notifier);
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.space) {
      controller.next();
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.pageUp) {
      controller.previous();
    } else if (event is KeyRepeatEvent) {
      return KeyEventResult.ignored;
    } else if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      controller.take();
    } else if (key == LogicalKeyboardKey.keyB || key == LogicalKeyboardKey.period) {
      controller.setMode(OutputMode.black);
    } else if (key == LogicalKeyboardKey.keyL) {
      controller.setMode(OutputMode.logo);
    } else if (key == LogicalKeyboardKey.keyX) {
      controller.setMode(OutputMode.clear);
    } else if (key == LogicalKeyboardKey.keyC) {
      controller.chorus();
    } else if (key == LogicalKeyboardKey.escape) {
      controller.setMode(OutputMode.live);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final theme = AppTheme.dark(base.colorScheme.primary);

    return ScrollConfiguration(
      behavior: const _ConsoleScrollBehavior(),
      child: Theme(
        data: theme,
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Scaffold(
            backgroundColor: const Color(0xFF0E1020),
            appBar: const _TopBar(),
            body: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => _focus.requestFocus(),
              child: LayoutBuilder(
                builder: (context, constraints) => Column(
                  children: [
                    // Studio mode, as in OBS: what is cued on the left, what
                    // the room sees on the right, the transition between them.
                    SizedBox(
                      // On a short screen the monitors give up height to the panels below,
                      // where the operator actually picks and controls things.
                      height: (constraints.maxHeight * (constraints.maxHeight < 700 ? 0.36 : 0.44)).clamp(170.0, 480.0),
                      child: const _StudioMonitors(),
                    ),
                    const Divider(height: 1),
                    const Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(width: 300, child: _Library()),
                          VerticalDivider(width: 1),
                          Expanded(child: _SlideGrid()),
                          VerticalDivider(width: 1),
                          SizedBox(width: 360, child: _LivePanel()),
                        ],
                      ),
                    ),
                    if (constraints.maxHeight >= 700) const _ShortcutBar(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Top bar

class _TopBar extends ConsumerWidget implements PreferredSizeWidget {
  const _TopBar();

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(presenterProvider);
    final controller = ref.read(presenterProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;
    final running = state.port != null;

    return AppBar(
      toolbarHeight: 64,
      backgroundColor: const Color(0xFF14172B),
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        tooltip: 'Volver (la proyección sigue)',
        onPressed: () => context.canPop() ? context.pop() : context.go('/'),
      ),
      title: Row(
        children: [
          const Flexible(
            child: Text('Proyección',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 16),
          Flexible(
              child: _StatusChip(
            color: running ? const Color(0xFFEF4444) : colorScheme.outline,
            text: running
                ? 'Transmitiendo · ${state.audience.screens} '
                    '${state.audience.screens == 1 ? 'pantalla' : 'pantallas'} · '
                    '${state.audience.followers} siguiendo'
                : (state.error ?? 'Iniciando…'),
          )),
        ],
      ),
      actions: [
        _ProjectButton(state: state),
        const SizedBox(width: 8),
        state.sharing
            ? FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
                onPressed: controller.stopShare,
                icon: const Icon(Icons.stop_screen_share_rounded),
                label: const Text('Dejar de compartir'),
              )
            : OutlinedButton.icon(
                onPressed: running ? controller.startShare : null,
                icon: const Icon(Icons.screen_share_rounded),
                label: const Text('Compartir pantalla'),
              ),
        const SizedBox(width: 8),
        state.casting.isEmpty
            ? OutlinedButton.icon(
                onPressed: running ? () => _showCast(context) : null,
                icon: const Icon(Icons.cast_rounded),
                label: const Text('Transmitir'),
              )
            : FilledButton.tonalIcon(
                onPressed: () => _showCast(context),
                icon: const Icon(Icons.cast_connected_rounded),
                label: Text(
                    state.casting.length == 1 ? 'Transmitiendo a 1 TV' : 'Transmitiendo a ${state.casting.length} TV'),
              ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: running ? () => _showComments(context) : null,
          icon: Badge(
            isLabelVisible: state.unreadComments > 0,
            label: Text('${state.unreadComments}'),
            child: const Icon(Icons.forum_outlined),
          ),
          label: const Text('Comentarios'),
        ),
        IconButton(
          tooltip: 'Ajustes de la pantalla',
          icon: const Icon(Icons.tune_rounded),
          onPressed: () => showDialog<void>(context: context, builder: (_) => const _StageSettingsDialog()),
        ),
        const SizedBox(width: 12),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _ProjectButton extends ConsumerWidget {
  const _ProjectButton({required this.state});

  final PresenterState state;

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(presenterProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final displays = await controller.displays();
    if (!context.mounted) return;

    DisplayInfo? target;
    if (displays.length > 1) {
      target = await showDialog<DisplayInfo>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('¿En qué pantalla proyectar?'),
          children: [
            for (final display in displays)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, display),
                child: ListTile(
                  leading: Icon(display.primary ? Icons.laptop_rounded : Icons.tv_rounded),
                  title: Text(display.label),
                  subtitle: Text(display.primary ? 'Donde está esta ventana' : 'Proyector o televisor'),
                ),
              ),
          ],
        ),
      );
      if (target == null) return;
    } else {
      target = displays.isEmpty ? null : displays.first;
      messenger.showSnackBar(const SnackBar(
        duration: Duration(seconds: 8),
        content: Text(
          'Solo hay una pantalla conectada: la salida se abre encima de esta ventana '
          '(sal con Alt+F4). Conecta el proyector por HDMI, o un televisor inalámbrico con Win+K.',
        ),
      ));
    }
    final opened = await controller.openOutput(target);
    if (!opened) {
      messenger.showSnackBar(const SnackBar(
        content: Text('No encontré Edge ni Chrome: abrí la salida en el navegador. Pulsa F11 para pantalla completa.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.outputOpen) {
      return FilledButton.tonalIcon(
        onPressed: () => ref.read(presenterProvider.notifier).closeOutput(),
        icon: const Icon(Icons.close_fullscreen_rounded),
        label: const Text('Cerrar salida'),
      );
    }
    return FilledButton.icon(
      onPressed: state.port == null ? null : () => _choose(context, ref),
      icon: const Icon(Icons.connected_tv_rounded),
      label: const Text('Proyectar en pantalla'),
    );
  }
}

void _showCast(BuildContext context) {
  showDialog<void>(context: context, builder: (_) => const _CastDialog());
}

/// "Transmitir a…": the Chromecasts on the network, like the cast button in
/// YouTube, with the QR codes for everything else.
class _CastDialog extends ConsumerStatefulWidget {
  const _CastDialog();

  @override
  ConsumerState<_CastDialog> createState() => _CastDialogState();
}

class _CastDialogState extends ConsumerState<_CastDialog> {
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(presenterProvider.notifier).scanCastDevices());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(presenterProvider);
    final controller = ref.read(presenterProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final devices = state.castDevices.where((device) => device.hasScreen).toList();

    return AlertDialog(
      title: Row(
        children: [
          const Expanded(child: Text('Transmitir a…')),
          state.scanning
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : IconButton(
                  tooltip: 'Buscar de nuevo',
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: controller.scanCastDevices,
                ),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (devices.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  state.scanning
                      ? 'Buscando Chromecast y Google TV en la red…'
                      : 'No encontré ningún Chromecast. Comprueba que está encendido y '
                          'en la misma Wi-Fi que este ordenador, y que Windows permite '
                          'la app en redes privadas.',
                ),
              ),
            for (final device in devices)
              _CastDeviceTile(
                device: device,
                casting: state.casting.contains(device.id),
                connecting: state.connecting.contains(device.id),
                onCast: () async {
                  setState(() => _error = null);
                  final error = await controller.castTo(device);
                  if (mounted && error != null) setState(() => _error = error);
                },
                onStop: () => controller.stopCast(device),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 14),
            Text(
              'El televisor muestra lo mismo que el proyector y cambia con cada diapositiva. '
              'Para un televisor con Miracast usa Win+K y “Proyectar en pantalla”.',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: state.port == null
              ? null
              : () {
                  Navigator.pop(context);
                  _showConnect(context, state);
                },
          icon: const Icon(Icons.qr_code_rounded),
          label: const Text('Smart TV y móviles (QR)'),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
      ],
    );
  }
}

class _CastDeviceTile extends StatelessWidget {
  const _CastDeviceTile({
    required this.device,
    required this.casting,
    required this.connecting,
    required this.onCast,
    required this.onStop,
  });

  final CastDevice device;
  final bool casting;
  final bool connecting;
  final VoidCallback onCast;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: casting ? colorScheme.primary.withValues(alpha: 0.2) : const Color(0xFF1B1F3B),
      child: ListTile(
        leading: Icon(casting ? Icons.cast_connected_rounded : Icons.tv_rounded,
            color: casting ? colorScheme.primary : null),
        title: Text(device.name),
        subtitle: Text(casting
            ? 'Transmitiendo'
            : connecting
                ? 'Conectando…'
                : (device.model ?? 'Chromecast')),
        trailing: connecting
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
            : casting
                ? OutlinedButton(onPressed: onStop, child: const Text('Detener'))
                : FilledButton(onPressed: onCast, child: const Text('Transmitir')),
      ),
    );
  }
}

void _showConnect(BuildContext context, PresenterState state) {
  showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        // Scrolls on a laptop screen at 150 %: the two codes and their help
        // are taller than what is left of 720 pixels.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Conectar dispositivos', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              const Text(
                'Todos deben estar en la misma red Wi-Fi que este ordenador. '
                'Si Windows pregunta por el firewall, permite el acceso en redes privadas.',
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _QrCard(
                      title: 'Pantalla / televisor',
                      url: state.screenUrl!,
                      help: 'Ábrelo en el navegador de un Smart TV, o en Chrome y '
                          'envíalo a un Chromecast con “Enviar…”. Doble clic: pantalla completa.',
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _QrCard(
                      title: 'Seguir en el móvil',
                      url: state.followUrl!,
                      help: 'Los asistentes ven la letra en su teléfono y pueden '
                          'enviarte comentarios y peticiones.',
                    ),
                  ),
                ],
              ),
              if (state.addresses.length > 1) ...[
                const SizedBox(height: 14),
                Text(
                  'Otras direcciones de este equipo: '
                  '${state.addresses.skip(1).map((ip) => '$ip:${state.port}').join(', ')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _QrCard extends StatelessWidget {
  const _QrCard({required this.title, required this.url, required this.help});

  final String title;
  final String url;
  final String help;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            color: Colors.white,
            child: QrImageView(data: url, size: 170),
          ),
          const SizedBox(height: 12),
          SelectableText(url, style: const TextStyle(fontWeight: FontWeight.w600)),
          TextButton.icon(
            onPressed: () => Clipboard.setData(ClipboardData(text: url)),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar enlace'),
          ),
          Text(help, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _StageSettingsDialog extends ConsumerStatefulWidget {
  const _StageSettingsDialog();

  @override
  ConsumerState<_StageSettingsDialog> createState() => _StageSettingsDialogState();
}

class _StageSettingsDialogState extends ConsumerState<_StageSettingsDialog> {
  late final _title = TextEditingController(text: ref.read(presenterProvider).logoTitle);
  late final _subtitle = TextEditingController(text: ref.read(presenterProvider).logoSubtitle);

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(presenterProvider);
    final controller = ref.read(presenterProvider.notifier);

    return AlertDialog(
      title: const Text('Ajustes de la pantalla'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pantalla de espera (tecla L)'),
            const SizedBox(height: 10),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Nombre'),
              onChanged: (value) => controller.setLogo(title: value),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subtitle,
              decoration: const InputDecoration(labelText: 'Lema o bienvenida'),
              onChanged: (value) => controller.setLogo(subtitle: value),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar el título arriba'),
              subtitle: const Text('“Himno 23 · …” sobre la letra'),
              value: state.showHeading,
              onChanged: controller.setShowHeading,
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Listo'))],
    );
  }
}

// ---------------------------------------------------------------------------
// Library

class _Library extends StatelessWidget {
  const _Library();

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 4,
      child: ColoredBox(
        color: Color(0xFF12152A),
        child: Column(
          children: [
            TabBar(
              labelPadding: EdgeInsets.zero,
              tabs: [
                Tab(icon: Icon(Icons.list_alt_rounded, size: 20), text: 'Culto'),
                Tab(icon: Icon(Icons.music_note_rounded, size: 20), text: 'Himnos'),
                Tab(icon: Icon(Icons.menu_book_rounded, size: 20), text: 'Biblia'),
                Tab(icon: Icon(Icons.notes_rounded, size: 20), text: 'Texto'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [_ServiceTab(), _HymnTab(), BibleLibraryTab(), _TextTab()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryRow extends StatelessWidget {
  const _LibraryRow({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colorScheme.primary.withValues(alpha: 0.22) : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
        leading: leading,
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
        onTap: onTap,
      ),
    );
  }
}

class _ServiceTab extends ConsumerWidget {
  const _ServiceTab();

  static IconData _icon(ServiceItemKind kind) => switch (kind) {
        ServiceItemKind.hymn => Icons.music_note_rounded,
        ServiceItemKind.verse => Icons.menu_book_rounded,
        ServiceItemKind.lesson => Icons.school_rounded,
        ServiceItemKind.moment => Icons.event_note_rounded,
      };

  /// The point's slides; for one that was only typed in ("Himno 102",
  /// "Salmos 62"), the hymn or passage it names. If that cannot be found the
  /// title slide still goes up: a service is never held up by a lookup.
  static Future<(PresenterDeck, String?)> _deckFor(WidgetRef ref, ServiceItem item) async {
    final lookup = serviceLookup(item);
    try {
      switch (lookup) {
        case HymnLookup(:final number):
          final hymns = await ref.read(hymnListProvider.future);
          final hymn = hymns.where((hymn) => hymn.number == number).firstOrNull;
          if (hymn != null) return (asServicePoint(item, hymnDeck(hymn)), null);
          return (serviceDeck(item), 'No encontré el himno $number en el himnario.');
        case PassageLookup(:final reference):
          final verses = await ref.read(bibleRepositoryProvider).getVerses(reference.book, chapter: reference.chapter);
          final selected = verses.where((verse) => reference.includes(verse.number)).toList();
          if (selected.isNotEmpty) return (asServicePoint(item, passageDeck(reference.label, selected)), null);
          return (serviceDeck(item), 'No encontré ${reference.label} en la Biblia.');
        case null:
          return (serviceDeck(item), null);
      }
    } catch (error) {
      return (serviceDeck(item), 'No pude buscar el texto de “${item.title}”: $error');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(serviceItemsProvider);
    // Loaded ahead, so the first click on a typed-in "Himno 102" is
    // answered at once instead of after the hymnal has been read.
    ref.watch(hymnListProvider);
    final openId = ref.watch(presenterProvider.select((state) => state.openDeck?.id));
    final liveId = ref.watch(presenterProvider.select((state) => state.liveDeck?.id));
    final controller = ref.read(presenterProvider.notifier);

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('El orden del culto está vacío.', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push(ServiceOrderPage.route),
              child: const Text('Preparar el culto'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final id = 'service#${item.key}';
        return _LibraryRow(
          leading: liveId == id
              ? const Icon(Icons.circle, color: Color(0xFFEF4444), size: 14)
              : Icon(_icon(item.kind), size: 20),
          title: '${index + 1}. ${item.title}',
          subtitle: item.subtitle ?? item.kind.label,
          selected: openId == id,
          onTap: () async {
            final (deck, problem) = await _deckFor(ref, item);
            controller.present(deck);
            // Said out loud: a silent fallback to the title left the operator
            // wondering why the psalm never came up.
            if (problem != null && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
            }
          },
        );
      },
    );
  }
}

class _HymnTab extends ConsumerStatefulWidget {
  const _HymnTab();

  @override
  ConsumerState<_HymnTab> createState() => _HymnTabState();
}

class _HymnTabState extends ConsumerState<_HymnTab> with AutomaticKeepAliveClientMixin {
  final _query = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final search = ref.watch(hymnSearchProvider);
    final openId = ref.watch(presenterProvider.select((state) => state.openDeck?.id));
    final controller = ref.read(presenterProvider.notifier);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          child: TextField(
            controller: _query,
            decoration: const InputDecoration(
              hintText: 'Número, título o letra',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              final results = search.valueOrNull?.search(_query.text);
              if (results != null && results.isNotEmpty) controller.open(hymnDeck(results.first.hymn));
            },
          ),
        ),
        Expanded(
          child: search.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text('$error')),
            data: (search) {
              final results = search.search(_query.text);
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final result = results[index];
                  final hymn = result.hymn;
                  return _LibraryRow(
                    leading: SizedBox(
                      width: 34,
                      child: Text('${hymn.number}',
                          textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    title: hymn.title,
                    subtitle: result.matchedLine,
                    selected: openId == 'hymn#${hymn.number}',
                    onTap: () => controller.open(hymnDeck(hymn)),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TextTab extends ConsumerStatefulWidget {
  const _TextTab();

  @override
  ConsumerState<_TextTab> createState() => _TextTabState();
}

class _TextTabState extends ConsumerState<_TextTab> with AutomaticKeepAliveClientMixin {
  final _title = TextEditingController();
  final _body = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        TextField(
          controller: _title,
          decoration: const InputDecoration(labelText: 'Título (opcional)', isDense: true),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _body,
          minLines: 8,
          maxLines: 16,
          decoration: const InputDecoration(
            labelText: 'Texto',
            alignLabelWithHint: true,
            helperText: 'Deja una línea en blanco para pasar a otra diapositiva.',
            helperMaxLines: 2,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () {
            final deck = textDeck(_title.text, _body.text);
            if (deck.slides.isEmpty) return;
            ref.read(presenterProvider.notifier).open(deck);
          },
          icon: const Icon(Icons.view_carousel_rounded),
          label: const Text('Crear diapositivas'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Slides of the open deck

class _SlideGrid extends ConsumerWidget {
  const _SlideGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(presenterProvider);
    final controller = ref.read(presenterProvider.notifier);
    final deck = state.openDeck;
    final textTheme = Theme.of(context).textTheme;

    if (deck == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.slideshow_rounded, size: 64, color: Colors.white.withValues(alpha: 0.25)),
            const SizedBox(height: 16),
            const Text('Elige un himno, un pasaje o un punto del culto.'),
            const SizedBox(height: 6),
            Text(
              'Clic en una diapositiva para ponerla en pantalla.',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    final isLiveDeck = state.liveDeck?.id == deck.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deck.title, style: textTheme.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (deck.subtitle != null) Text(deck.subtitle!, style: textTheme.bodySmall),
                  ],
                ),
              ),
              if (deck.chorusIndex != null)
                OutlinedButton.icon(
                  onPressed: () => controller.show(deck, deck.chorusIndex!),
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('Coro (C)'),
                ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => controller.show(deck, 0),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Empezar'),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 340,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 16 / 11,
            ),
            itemCount: deck.slides.length,
            itemBuilder: (context, index) {
              final slide = deck.slides[index];
              final live = isLiveDeck && state.liveIndex == index && state.mode == OutputMode.live;
              final cued = isLiveDeck && state.liveIndex == index && !live;
              final preview = state.previewDeck?.id == deck.id && state.previewIndex == index;
              return _SlideTile(
                index: index,
                slide: slide,
                theme: state.theme,
                scale: state.scale,
                showHeading: state.showHeading,
                live: live,
                cued: cued,
                preview: preview,
                onTap: () => controller.select(deck, index),
                onDoubleTap: () => controller.show(deck, index),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The tile last clicked and when, to tell a double click from two clicks.
(int, DateTime)? _lastClick;

class _SlideTile extends StatelessWidget {
  const _SlideTile({
    required this.index,
    required this.slide,
    required this.theme,
    required this.scale,
    required this.showHeading,
    required this.live,
    required this.cued,
    required this.preview,
    required this.onTap,
    required this.onDoubleTap,
  });

  final int index;
  final PresenterSlide slide;
  final StageTheme theme;
  final double scale;
  final bool showHeading;
  final bool live;
  final bool cued;
  final bool preview;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  @override
  Widget build(BuildContext context) {
    const liveColor = Color(0xFFEF4444);
    final borderColor = live
        ? liveColor
        : preview
            ? _previewColor
            : cued
                ? const Color(0xFFF59E0B)
                : Colors.white.withValues(alpha: 0.08);

    return InkWell(
      // A click acts at once. With Flutter's own double-tap every click
      // waited a third of a second to rule one out, and a second click
      // that came sooner, as they do on a touchpad, was taken as a double
      // click and sent the slide on air.
      onTap: () {
        final now = DateTime.now();
        final last = _lastClick;
        _lastClick = (index, now);
        if (last != null && last.$1 == index && now.difference(last.$2) < const Duration(milliseconds: 350)) {
          _lastClick = null;
          onDoubleTap();
        } else {
          onTap();
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF181B33),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: live || cued || preview ? 3 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SlideCanvas(theme: theme, slide: slide, scale: scale, showHeading: showHeading),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        slide.label ?? (slide.text.isEmpty ? 'Título' : ''),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: slide.isChorus ? theme.accent : Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (preview && !live)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: _previewColor, borderRadius: BorderRadius.circular(4)),
                        child: const Text('PREVIA',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.black)),
                      ),
                    if (live)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: liveColor, borderRadius: BorderRadius.circular(4)),
                        child: const Text('EN VIVO',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Studio monitors

const _previewColor = Color(0xFF22C55E);
const _liveColor = Color(0xFFEF4444);

class _StudioMonitors extends ConsumerWidget {
  const _StudioMonitors();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(presenterProvider);
    final controller = ref.read(presenterProvider.notifier);

    final preview = state.previewSlide;
    final live = state.liveSlide;

    return ColoredBox(
      color: const Color(0xFF0A0C18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Monitor(
                color: _previewColor,
                title: 'VISTA PREVIA',
                subtitle: state.studioMode ? 'Lo siguiente' : 'Modo directo',
                caption: preview == null
                    ? 'Nada preparado: elige una diapositiva'
                    : _describe(state.previewDeck!, state.previewIndex!),
                canvas: preview == null
                    ? const _EmptyMonitor(text: 'Sin vista previa')
                    : SlideCanvas(
                        theme: state.theme,
                        slide: preview,
                        scale: state.scale,
                        showHeading: state.showHeading,
                        notice: state.notice,
                        comment: state.featuredComment,
                        joinUrl: state.showJoinQr ? state.followUrl : null,
                      ),
              ),
            ),
            SizedBox(width: 170, child: _TransitionColumn(state: state, controller: controller)),
            Expanded(
              child: _Monitor(
                color: _liveColor,
                title: 'EN VIVO',
                subtitle: state.mode == OutputMode.live ? null : state.mode.label,
                caption: state.mode == OutputMode.live && live != null
                    ? _describe(state.liveDeck!, state.liveIndex!)
                    : state.mode == OutputMode.screen
                        ? 'Pantalla compartida'
                        : state.mode.label,
                destinations: _destinations(state),
                canvas: SlideCanvas(
                  theme: state.theme,
                  slide: live,
                  mode: state.mode,
                  scale: state.scale,
                  showHeading: state.showHeading,
                  logoTitle: state.logoTitle,
                  logoSubtitle: state.logoSubtitle,
                  notice: state.notice,
                  comment: state.featuredComment,
                  joinUrl: state.showJoinQr ? state.followUrl : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _describe(PresenterDeck deck, int index) {
    final slide = deck.slides[index];
    return '${deck.title} · ${slide.label ?? '${index + 1} de ${deck.slides.length}'}';
  }

  /// Where the program is going right now.
  static List<String> _destinations(PresenterState state) {
    final tvs = state.castDevices.where((device) => state.casting.contains(device.id)).map((device) => device.name);
    return [
      if (state.outputOpen) 'Proyector',
      ...tvs,
      if (state.audience.followers > 0)
        '${state.audience.followers} ${state.audience.followers == 1 ? 'móvil' : 'móviles'}',
    ];
  }
}

class _Monitor extends StatelessWidget {
  const _Monitor({
    required this.color,
    required this.title,
    required this.caption,
    required this.canvas,
    this.subtitle,
    this.destinations,
  });

  final Color color;
  final String title;
  final String? subtitle;
  final String caption;
  final Widget canvas;

  /// Only on the program monitor: where it is being sent.
  final List<String>? destinations;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final destinations = this.destinations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: color == _previewColor ? Colors.black : Colors.white,
                ),
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(width: 8),
              Text(subtitle!, style: textTheme.bodySmall),
            ],
            const Spacer(),
            if (destinations != null)
              Flexible(
                flex: 4,
                child: destinations.isEmpty
                    ? Text('Sin pantallas conectadas', style: textTheme.bodySmall, overflow: TextOverflow.ellipsis)
                    : Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 6,
                        children: [
                          for (final destination in destinations)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    destination == 'Proyector'
                                        ? Icons.connected_tv_rounded
                                        : destination.contains('móvil')
                                            ? Icons.smartphone_rounded
                                            : Icons.cast_connected_rounded,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(destination, style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: color, width: 2),
                  borderRadius: BorderRadius.circular(6),
                ),
                clipBehavior: Clip.antiAlias,
                child: canvas,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(caption,
            maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: textTheme.bodySmall),
      ],
    );
  }
}

class _EmptyMonitor extends StatelessWidget {
  const _EmptyMonitor({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF14172B),
      child: Center(child: Text(text, style: const TextStyle(color: Colors.white38))),
    );
  }
}

class _TransitionColumn extends StatelessWidget {
  const _TransitionColumn({required this.state, required this.controller});

  final PresenterState state;
  final PresenterController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canTake = state.previewSlide != null || state.mode != OutputMode.live;

    // On a short screen everything tightens so the column still fits
    // beside the monitors, which have given up height to the panels below.
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxHeight < 300;
      final gap = compact ? 6.0 : 12.0;
      // And if it still does not fit, it is drawn a little smaller rather
      // than cut off.
      return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: (constraints.maxWidth - 28).clamp(0.0, double.infinity),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: _liveColor,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: compact ? 8 : 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: canTake ? controller.take : null,
                          child: Column(
                            children: [
                              Icon(Icons.double_arrow_rounded, size: compact ? 22 : 28),
                              const SizedBox(height: 2),
                              const Text('Transición', style: TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        if (!compact) ...[
                          const SizedBox(height: 4),
                          Text('Enter', textAlign: TextAlign.center, style: textTheme.labelSmall),
                        ],
                        SizedBox(height: gap),
                        Row(
                          children: [
                            for (final (fade, label) in const [(true, 'Fundido'), (false, 'Corte')])
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(right: fade ? 4 : 0),
                                  child: ChoiceChip(
                                    label: SizedBox(
                                        width: double.infinity, child: Text(label, textAlign: TextAlign.center)),
                                    labelStyle: const TextStyle(fontSize: 12),
                                    labelPadding: EdgeInsets.zero,
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    showCheckmark: false,
                                    visualDensity: VisualDensity.compact,
                                    selected: state.fade == fade,
                                    onSelected: (_) => controller.setFade(fade),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: gap),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton.filledTonal(
                              tooltip: 'Anterior (←)',
                              visualDensity: compact ? VisualDensity.compact : null,
                              onPressed: controller.previous,
                              icon: const Icon(Icons.chevron_left_rounded),
                            ),
                            IconButton.filledTonal(
                              tooltip: 'Siguiente (→)',
                              visualDensity: compact ? VisualDensity.compact : null,
                              onPressed: controller.next,
                              icon: const Icon(Icons.chevron_right_rounded),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 2 : 8),
                        Tooltip(
                          message: 'Activado: un clic prepara la diapositiva y “Transición” la pone en vivo.\n'
                              'Desactivado: un clic la pone en vivo al instante.\n'
                              'Doble clic siempre la pone en vivo.',
                          child: Row(
                            children: [
                              Expanded(child: Text('Modo estudio', style: textTheme.bodySmall)),
                              Switch(
                                value: state.studioMode,
                                onChanged: controller.setStudioMode,
                                materialTapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ))));
    });
  }
}

// ---------------------------------------------------------------------------
// Live panel

class _LivePanel extends ConsumerStatefulWidget {
  const _LivePanel();

  @override
  ConsumerState<_LivePanel> createState() => _LivePanelState();
}

class _LivePanelState extends ConsumerState<_LivePanel> {
  final _notice = TextEditingController();

  static const _quickNotices = [
    'Por favor, silencien sus teléfonos',
    'Bienvenidos',
    'Momento de la ofrenda',
    'Oremos',
  ];

  @override
  void dispose() {
    _notice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(presenterProvider);
    final controller = ref.read(presenterProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: const Color(0xFF12152A),
      child: DefaultTabController(
        length: 3,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('SALIDA', style: textTheme.labelLarge?.copyWith(letterSpacing: 1.5)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('En pantalla: ${state.mode.label}',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final (mode, icon, key) in const [
                        (OutputMode.live, Icons.subject_rounded, 'Esc'),
                        (OutputMode.clear, Icons.format_clear_rounded, 'X'),
                        (OutputMode.logo, Icons.church_rounded, 'L'),
                        (OutputMode.black, Icons.dark_mode_rounded, 'B'),
                        (OutputMode.screen, Icons.screen_share_rounded, ''),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: _ModeButton(
                              icon: icon,
                              label: mode == OutputMode.live
                                  ? 'Texto'
                                  : mode == OutputMode.screen
                                      ? 'Pantalla'
                                      : mode.label,
                              shortcut: key,
                              selected: state.mode == mode,
                              onTap: () => controller.setMode(mode),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            TabBar(
              labelPadding: EdgeInsets.zero,
              tabs: [
                const Tab(height: 40, text: 'Estilo'),
                Tab(
                  height: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Aviso'),
                      if (state.notice != null) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.circle, size: 8, color: Colors.red.shade400),
                      ],
                    ],
                  ),
                ),
                Tab(
                  height: 40,
                  child: Badge(
                    isLabelVisible: state.comments.isNotEmpty,
                    label: Text('${state.comments.length}'),
                    offset: const Offset(14, -6),
                    child: const Text('Comentarios'),
                  ),
                ),
              ],
            ),
            Expanded(
              child: TabBarView(
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _tab([
                    Text('Estilo', style: textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        for (final theme in state.themes)
                          _ThemeSwatch(
                            theme: theme,
                            selected: theme.id == state.theme.id,
                            onTap: () => controller.setTheme(theme),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => _StyleEditorDialog(initial: state.customTheme ?? state.theme),
                      ),
                      icon: const Icon(Icons.palette_outlined, size: 18),
                      label: Text(state.customTheme == null ? 'Crear mi estilo (colores y letra)' : 'Editar mi estilo'),
                    ),
                    const Divider(height: 28),
                    Row(
                      children: [
                        Text('Tamaño de letra', style: textTheme.labelLarge),
                        const Spacer(),
                        Text('${(state.scale * 100).round()} %', style: textTheme.labelLarge),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Letra más pequeña',
                          icon: const Icon(Icons.text_decrease_rounded),
                          onPressed: () => controller.setScale(state.scale - 0.1),
                        ),
                        Expanded(
                          child: Slider(
                            value: state.scale,
                            min: PresenterController.minScale,
                            max: PresenterController.maxScale,
                            divisions: 15,
                            label: '${(state.scale * 100).round()} %',
                            onChanged: controller.setScale,
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Letra más grande',
                          icon: const Icon(Icons.text_increase_rounded),
                          onPressed: () => controller.setScale(state.scale + 0.1),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: state.scale == 1.0 ? null : () => controller.setScale(1.0),
                        child: const Text('Volver a 100 %'),
                      ),
                    ),
                    Text(
                      'Un texto largo que ya llena la pantalla no puede crecer más. '
                      'Para letra aún más grande, divídelo en más diapositivas.',
                      style: textTheme.bodySmall,
                    ),
                    const Divider(height: 28),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Mostrar título arriba'),
                      subtitle: const Text('Nombre del himno o del pasaje'),
                      value: state.showHeading,
                      onChanged: controller.setShowHeading,
                    ),
                  ]),
                  _tab([
                    if (state.notice != null) ...[
                      Card(
                        color: colorScheme.primary.withValues(alpha: 0.2),
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('EN PANTALLA',
                                        style: textTheme.labelSmall?.copyWith(color: colorScheme.primary)),
                                    const SizedBox(height: 4),
                                    Text(state.notice!),
                                  ],
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => controller.setNotice(null),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                label: const Text('Quitar'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text('Escribe un aviso', style: textTheme.labelLarge),
                    const SizedBox(height: 4),
                    Text('Sale como una franja abajo, sobre la letra o la pantalla.', style: textTheme.bodySmall),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notice,
                      minLines: 2,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Ej.: El culto de jóvenes es el sábado a las 18:00',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () {
                        controller.setNotice(_notice.text);
                        _notice.clear();
                      },
                      icon: const Icon(Icons.campaign_rounded),
                      label: const Text('Mostrar aviso'),
                    ),
                    const SizedBox(height: 18),
                    Text('Avisos rápidos', style: textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final text in _quickNotices)
                          ActionChip(
                            label: Text(text),
                            onPressed: () => controller.setNotice(text),
                          ),
                      ],
                    ),
                  ]),
                  _tab([
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _showComments(context),
                        icon: const Icon(Icons.open_in_full_rounded, size: 18),
                        label: const Text('Abrir en grande (con QR)'),
                      ),
                    ),
                    _Comments(state: state),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One tab: a list that scrolls on its own, with room at the bottom so the
  /// last control never sits against the edge.
  Widget _tab(List<Widget> children) {
    return ListView(primary: false, padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: children);
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.icon,
    required this.label,
    required this.shortcut,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String shortcut;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: shortcut.isEmpty ? label : '$label ($shortcut)',
      child: Material(
        color: selected ? colorScheme.primary : const Color(0xFF1B1F3B),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Icon(icon, size: 20, color: selected ? colorScheme.onPrimary : null),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: TextStyle(fontSize: 11, color: selected ? colorScheme.onPrimary : null),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.theme, required this.selected, required this.onTap});

  final StageTheme theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The name under the colour is part of the button: a click on the
    // word "Noche" did nothing before.
    return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 62,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: theme.name,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 62,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [theme.top, theme.bottom],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? theme.accent : Colors.white.withValues(alpha: 0.15),
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    child: Text('Aa',
                        style: TextStyle(
                          color: theme.text,
                          fontFamily: theme.serif ? 'Georgia' : null,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                theme.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w400),
              ),
            ],
          ),
        ));
  }
}

class _Comments extends ConsumerWidget {
  const _Comments({required this.state});

  final PresenterState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(presenterProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final comments = state.comments;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Comentarios', style: textTheme.labelLarge),
            const SizedBox(width: 8),
            if (comments.isNotEmpty) Badge(label: Text('${comments.length}'), backgroundColor: colorScheme.primary),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text('QR para comentar en pantalla'),
          subtitle: const Text('La gente lo escanea con el móvil y te escribe'),
          value: state.showJoinQr,
          onChanged: controller.setShowJoinQr,
        ),
        if (comments.isEmpty)
          Text(
            'Aquí llegan los mensajes. Nada sale en pantalla hasta que pulses “Mostrar”. '
            'Quien escribe debe estar en la misma Wi-Fi que este ordenador.',
            style: textTheme.bodySmall,
          ),
        for (final comment in comments) _CommentCard(comment: comment, state: state, controller: controller),
      ],
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({required this.comment, required this.state, required this.controller});

  final AudienceComment comment;
  final PresenterState state;
  final PresenterController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final onScreen = comment.id == state.featuredCommentId;

    return Card(
      margin: const EdgeInsets.only(top: 8),
      color: onScreen ? colorScheme.primary.withValues(alpha: 0.25) : const Color(0xFF1B1F3B),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${comment.name} · '
              '${comment.at.hour.toString().padLeft(2, '0')}:'
              '${comment.at.minute.toString().padLeft(2, '0')}'
              '${onScreen ? ' · EN PANTALLA' : ''}',
              style: textTheme.labelSmall?.copyWith(color: onScreen ? colorScheme.primary : null),
            ),
            const SizedBox(height: 4),
            SelectableText(comment.text),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => controller.removeComment(comment),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Descartar'),
                ),
                const SizedBox(width: 4),
                onScreen
                    ? OutlinedButton.icon(
                        onPressed: () => controller.toggleFeatured(comment),
                        icon: const Icon(Icons.visibility_off_rounded, size: 18),
                        label: const Text('Quitar'),
                      )
                    : FilledButton.icon(
                        onPressed: () => controller.toggleFeatured(comment),
                        icon: const Icon(Icons.present_to_all_rounded, size: 18),
                        label: const Text('Mostrar'),
                      ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The comments in one place: how the room sends them, and every message,
/// ready to put on the screens.
void _showComments(BuildContext context) {
  showDialog<void>(context: context, builder: (_) => const _CommentsDialog());
}

class _CommentsDialog extends ConsumerStatefulWidget {
  const _CommentsDialog();

  @override
  ConsumerState<_CommentsDialog> createState() => _CommentsDialogState();
}

class _CommentsDialogState extends ConsumerState<_CommentsDialog> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(presenterProvider.notifier).markCommentsRead());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(presenterProvider);
    final textTheme = Theme.of(context).textTheme;
    // Whatever arrives while it is open has been seen.
    if (state.unreadComments > 0) {
      Future.microtask(() => ref.read(presenterProvider.notifier).markCommentsRead());
    }
    final url = state.followUrl;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 260,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cómo comentan', style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    const Text(
                      '1. Conectan el móvil a la misma Wi-Fi.\n'
                      '2. Escanean este código (o el de la pantalla).\n'
                      '3. Escriben y pulsan Enviar.',
                    ),
                    const SizedBox(height: 14),
                    if (url != null)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          color: Colors.white,
                          child: QrImageView(data: url, size: 180),
                        ),
                      ),
                    if (url != null) ...[
                      const SizedBox(height: 8),
                      Center(child: SelectableText(url, style: textTheme.bodySmall)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: SingleChildScrollView(child: _Comments(state: state))),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Style editor

const _palette = [
  Color(0xFF000000),
  Color(0xFF1F2937),
  Color(0xFF04060F),
  Color(0xFF101A3A),
  Color(0xFF1E3A8A),
  Color(0xFF0B4F5C),
  Color(0xFF14532D),
  Color(0xFF3B0764),
  Color(0xFF4A1D2E),
  Color(0xFF7F1D1D),
  Color(0xFF78350F),
  Color(0xFFE8C46A),
  Color(0xFFF3B27A),
  Color(0xFF8FE3D9),
  Color(0xFF93C5FD),
  Color(0xFFF9A8D4),
  Color(0xFFE9ECF3),
  Color(0xFFFFF7EC),
  Color(0xFFFFFFFF),
];

class _StyleEditorDialog extends ConsumerStatefulWidget {
  const _StyleEditorDialog({required this.initial});

  final StageTheme initial;

  @override
  ConsumerState<_StyleEditorDialog> createState() => _StyleEditorDialogState();
}

class _StyleEditorDialogState extends ConsumerState<_StyleEditorDialog> {
  late StageTheme _theme = widget.initial;

  static const _sample = PresenterSlide(
    text: 'Grande es tu fidelidad, oh Dios mi Padre,\nno hay sombra de duda ni de variación.',
    heading: 'Himno · Ejemplo',
    label: 'Estrofa 1',
  );

  Widget _colorRow(String label, Color value, StageTheme Function(Color) apply) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final color in _palette)
                InkWell(
                  onTap: () => setState(() => _theme = apply(color)),
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color.toARGB32() == value.toARGB32() ? Colors.white : Colors.white24,
                        width: color.toARGB32() == value.toARGB32() ? 3 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(presenterProvider);

    return AlertDialog(
      title: const Text('Mi estilo'),
      content: SizedBox(
        width: 760,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _colorRow('Fondo (arriba)', _theme.top, (c) => _theme.copyWith(top: c)),
                    _colorRow('Fondo (abajo)', _theme.bottom, (c) => _theme.copyWith(bottom: c)),
                    _colorRow('Letra', _theme.text, (c) => _theme.copyWith(text: c)),
                    _colorRow('Detalles (título, número, líneas)', _theme.accent, (c) => _theme.copyWith(accent: c)),
                    Text('Tipo de letra', style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 6),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('Clásica')),
                        ButtonSegment(value: false, label: Text('Moderna')),
                      ],
                      selected: {_theme.serif},
                      onSelectionChanged: (selection) =>
                          setState(() => _theme = _theme.copyWith(serif: selection.first)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            SizedBox(
              width: 340,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vista previa', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SlideCanvas(theme: _theme, slide: _sample, scale: state.scale),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Empieza desde el estilo que tenías elegido. Se guarda en este ordenador.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            ref.read(presenterProvider.notifier).saveCustomTheme(_theme);
            Navigator.pop(context);
          },
          child: const Text('Guardar y usar'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _ShortcutBar extends StatelessWidget {
  const _ShortcutBar();

  @override
  Widget build(BuildContext context) {
    const shortcuts = [
      ('Enter', 'transición'),
      ('→ / Espacio', 'siguiente'),
      ('←', 'anterior'),
      ('C', 'coro'),
      ('B', 'negro'),
      ('L', 'logo'),
      ('X', 'sin texto'),
      ('Esc', 'volver al texto'),
    ];
    return Container(
      color: const Color(0xFF0A0C18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Wrap(
        spacing: 18,
        children: [
          for (final (key, action) in shortcuts)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white24),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(key, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 6),
                Text(action, style: const TextStyle(fontSize: 12, color: Colors.white60)),
              ],
            ),
        ],
      ),
    );
  }
}
