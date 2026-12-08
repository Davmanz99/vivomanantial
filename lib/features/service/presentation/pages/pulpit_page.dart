import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/service_item.dart';
import '../../domain/passage_reference.dart';
import '../providers/service_order_providers.dart';

/// Modo púlpito: the order of service run one screen at a time.
///
/// Everything here is shaped by being used in front of people. The system
/// bars are hidden so a stray notification can't land on the projected text;
/// advancing is a tap anywhere on the right half of the screen, so it works
/// with the phone held low and without looking; the text size is adjustable
/// on the spot because the person leading may be reading it at arm's length
/// from a lectern.
///
/// It reads only from the already-loaded order, so it cannot fail to open
/// mid-service — the one moment in the app where a spinner would be worst.
class PulpitPage extends ConsumerStatefulWidget {
  const PulpitPage({super.key});

  static const route = '/culto/pulpito';

  @override
  ConsumerState<PulpitPage> createState() => _PulpitPageState();
}

class _PulpitPageState extends ConsumerState<PulpitPage> {
  final _pageController = PageController();

  /// Independent of the reading size used everywhere else: what is
  /// comfortable for reading in a chair is far too small for the platform,
  /// and changing one must not change the other.
  double _fontSize = 30;

  int _index = 0;

  /// Whether the header and footer are showing. They start visible so the
  /// controls are discoverable, and a tap in the middle band hides them for
  /// a clean screen.
  bool _chromeVisible = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    // Restoring in dispose rather than on the close button covers leaving by
    // the system back gesture too, which would otherwise strand the rest of
    // the app with no status bar.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pageController.dispose();
    super.dispose();
  }

  void _go(int index, int total) {
    if (index < 0 || index >= total) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  void _resize(double delta) {
    setState(() => _fontSize = (_fontSize + delta).clamp(18, 64));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final slides = serviceSlides(ref.watch(serviceItemsProvider));

    if (slides.isEmpty) {
      // Reachable if the order was emptied on another screen while this one
      // sat in the back stack.
      return Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('El orden está vacío'),
          ),
        ),
      );
    }

    final index = _index.clamp(0, slides.length - 1);
    final slide = slides[index];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: slides.length,
            onPageChanged: (value) => setState(() => _index = value),
            itemBuilder: (context, position) => _SlideView(
              slide: slides[position],
              fontSize: _fontSize,
            ),
          ),
          // Above the pages so a tap lands here rather than starting a drag:
          // the sides step, the middle band toggles the chrome.
          Positioned.fill(
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _go(index - 1, slides.length),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => setState(() => _chromeVisible = !_chromeVisible),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _go(index + 1, slides.length),
                  ),
                ),
              ],
            ),
          ),
          // The sides advance and the middle hides the chrome, and until now
          // nothing on screen said so. Marked with the faintest possible
          // chevrons rather than a hint that has to be dismissed: they cost
          // no attention, they never need explaining twice, and they leave
          // with the rest of the chrome when the screen is meant to be clean.
          if (_chromeVisible) ...[
            _EdgeHint(
                alignment: Alignment.centerLeft, icon: Icons.chevron_left, visible: index > 0),
            _EdgeHint(
              alignment: Alignment.centerRight,
              icon: Icons.chevron_right,
              visible: index < slides.length - 1,
            ),
          ],
          if (_chromeVisible)
            _PulpitHeader(
              slide: slide,
              position: index + 1,
              total: slides.length,
              onClose: () => Navigator.of(context).maybePop(),
              onSmaller: () => _resize(-3),
              onLarger: () => _resize(3),
              onJump: () => _openJumpSheet(slides, index),
            ),
          if (_chromeVisible)
            _PulpitFooter(
              slide: slide,
              progress: (index + 1) / slides.length,
            ),
        ],
      ),
    );
  }

  /// The index of the service, reachable without paging through it: if the
  /// meeting skips a hymn or takes the reading early, the leader has to land
  /// on the right point in one tap.
  Future<void> _openJumpSheet(List<ServiceSlide> slides, int current) async {
    // One entry per point of the order, not per screen.
    final firstSlideOf = <String, int>{};
    for (var i = 0; i < slides.length; i++) {
      firstSlideOf.putIfAbsent(slides[i].item.key, () => i);
    }

    final target = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final entry in firstSlideOf.entries)
              ListTile(
                selected: slides[current].item.key == entry.key,
                leading: Text('${firstSlideOf.keys.toList().indexOf(entry.key) + 1}'),
                title: Text(
                  slides[entry.value].item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.of(context).pop(entry.value),
              ),
          ],
        ),
      ),
    );

    if (target == null || !mounted) return;
    _pageController.jumpToPage(target);
  }
}

/// The barely-there arrow at one edge, saying that half of the screen steps.
class _EdgeHint extends StatelessWidget {
  const _EdgeHint({required this.alignment, required this.icon, required this.visible});

  final Alignment alignment;
  final IconData icon;

  /// Hidden at the ends of the run, where that side does nothing — an arrow
  /// that is not going to respond is worse than no arrow.
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();

    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(
            icon,
            size: 30,
            color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.28),
          ),
        ),
      ),
    );
  }
}

/// One screen of the run: the block of text, centred and free of chrome.
class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.fontSize});

  final ServiceSlide slide;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final block = slide.block;

    // A moment with no passages — "Ofrenda", "Anuncios". Its title is the
    // screen, with its notes under it: for a point like the sermon those
    // notes are the outline, and this is where the preacher reads them.
    if (block == null) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 96, 26, 96),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                slide.item.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: fontSize + 6,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: colorScheme.onSurface,
                ),
              ),
              if (slide.item.notes != null) ...[
                const SizedBox(height: 22),
                Text(
                  slide.item.notes!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: fontSize * 0.62,
                    height: 1.6,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final reference = block.label == null ? null : splitReferenceLabel(block.label!);

    return SafeArea(
      child: SingleChildScrollView(
        // Padded clear of the header and footer so the first and last lines
        // are never hidden behind them.
        padding: const EdgeInsets.fromLTRB(26, 96, 26, 96),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The reference over the text, so the congregation can follow in
            // their own Bible — the single thing a projected passage most
            // needs and the one most often left off.
            if (reference != null) ...[
              // Same shape as the printed sheet: book in bold, chapter and
              // verses in italic. Someone following on paper and someone
              // reading the screen are looking at the same thing.
              Text.rich(
                textAlign: TextAlign.center,
                TextSpan(
                  style: TextStyle(
                    fontSize: fontSize * 0.55,
                    letterSpacing: 0.8,
                    color: colorScheme.primary,
                  ),
                  children: [
                    TextSpan(
                      text: reference.book,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    if (reference.numbers.isNotEmpty)
                      TextSpan(
                        text: ' ${reference.numbers}',
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
            Text(
              block.text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                height: 1.6,
                fontFamilyFallback: AppTheme.scriptureFontFallback,
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulpitHeader extends StatelessWidget {
  const _PulpitHeader({
    required this.slide,
    required this.position,
    required this.total,
    required this.onClose,
    required this.onSmaller,
    required this.onLarger,
    required this.onJump,
  });

  final ServiceSlide slide;
  final int position;
  final int total;
  final VoidCallback onClose;
  final VoidCallback onSmaller;
  final VoidCallback onLarger;
  final VoidCallback onJump;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          color: AppTheme.panelBackground(colorScheme).withValues(alpha: 0.92),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Salir del modo púlpito',
                onPressed: onClose,
              ),
              Expanded(
                child: InkWell(
                  onTap: onJump,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slide.item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '$position de $total',
                          style: TextStyle(
                            fontSize: 11,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.format_list_bulleted_rounded, size: 20),
                tooltip: 'Ir a otro punto',
                onPressed: onJump,
              ),
              IconButton(
                icon: const Icon(Icons.text_decrease, size: 20),
                tooltip: 'Texto más pequeño',
                onPressed: onSmaller,
              ),
              IconButton(
                icon: const Icon(Icons.text_increase, size: 22),
                tooltip: 'Texto más grande',
                onPressed: onLarger,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PulpitFooter extends StatelessWidget {
  const _PulpitFooter({required this.slide, required this.progress});

  final ServiceSlide slide;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final label = switch (slide.item.kind) {
      _ when slide.total <= 1 => slide.block?.label ?? slide.item.kind.label,
      ServiceItemKind.hymn => 'Estrofa ${slide.position} de ${slide.total}',
      _ => '${slide.position} de ${slide.total}',
    };

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              backgroundColor: colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}
