import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/presenter_models.dart';

/// A slide drawn the way the projector page draws it, for the thumbnails
/// and the live monitor in the console.
///
/// Laid out on a fixed 1600×900 stage and scaled down, so a thumbnail breaks
/// its lines in the same places the projector will.
class SlideCanvas extends StatelessWidget {
  const SlideCanvas({
    super.key,
    required this.theme,
    this.slide,
    this.mode = OutputMode.live,
    this.scale = 1.0,
    this.showHeading = true,
    this.logoTitle = '',
    this.logoSubtitle = '',
    this.notice,
    this.comment,
    this.joinUrl,
  });

  final StageTheme theme;
  final PresenterSlide? slide;
  final OutputMode mode;
  final double scale;
  final bool showHeading;
  final String logoTitle;
  final String logoSubtitle;
  final String? notice;
  final AudienceComment? comment;

  /// When set, the "Escanea para comentar" card in the corner.
  final String? joinUrl;

  static const _w = 1600.0;

  /// Side margin; a larger size gives some of it up, as on the projector.
  double get _margin => 112 * (scale > 1 ? 1 / scale : 1);
  static const _h = 900.0;

  @override
  Widget build(BuildContext context) {
    // The reader's text size from Ajustes must not reach the stage: the
    // projector ignores it, and the fit below measures without it — with it
    // applied the last line was cut off.
    return MediaQuery.withNoTextScaling(
      // Nor the theme's text style: Material's body style adds letter
      // spacing, which widened every line past what the fit measured.
      child: DefaultTextStyle(
        style: const TextStyle(),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRect(
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(width: _w, height: _h, child: _stage()),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle get _bodyStyle => TextStyle(
        color: theme.text,
        fontFamily: theme.serif ? 'Georgia' : 'Segoe UI',
        fontFamilyFallback: theme.serif ? AppTheme.scriptureFontFallback : null,
        fontWeight: theme.serif ? FontWeight.w500 : FontWeight.w600,
        height: 1.28,
        shadows: theme.isLight ? null : const [Shadow(color: Color(0x73000000), blurRadius: 18, offset: Offset(0, 2))],
      );

  TextStyle _kicker(double size) => TextStyle(
        color: theme.accent.withValues(alpha: 0.9),
        fontSize: size,
        letterSpacing: size * 0.3,
        fontWeight: FontWeight.w500,
      );

  Widget _stage() {
    if (mode == OutputMode.black) return const ColoredBox(color: Colors.black);

    final background = DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -1),
          radius: 1.5,
          colors: [theme.top, theme.bottom],
          stops: const [0, 0.75],
        ),
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        background,
        if (mode == OutputMode.screen)
          const ColoredBox(
            color: Colors.black,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.screen_share_rounded, color: Colors.white54, size: 160),
                  SizedBox(height: 24),
                  Text('Pantalla compartida', style: TextStyle(color: Colors.white70, fontSize: 56, letterSpacing: 2)),
                ],
              ),
            ),
          ),
        if (mode == OutputMode.logo) _logo(),
        if (mode == OutputMode.live && slide != null) _slide(slide!),
        if (comment != null) _comment(comment!),
        if (joinUrl != null && mode != OutputMode.screen) _join(joinUrl!),
        if (notice != null) _notice(notice!),
      ],
    );
  }

  Widget _logo() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            logoTitle,
            textAlign: TextAlign.center,
            style: _bodyStyle.copyWith(fontSize: 110, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 34),
          Container(
            width: 150,
            height: 6,
            decoration: BoxDecoration(color: theme.accent, borderRadius: BorderRadius.circular(6)),
          ),
          const SizedBox(height: 30),
          Text(logoSubtitle.toUpperCase(), style: _kicker(28)),
        ],
      ),
    );
  }

  Widget _slide(PresenterSlide slide) {
    if (slide.text.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 110),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (slide.label != null) Text(slide.label!.toUpperCase(), style: _kicker(26)),
              const SizedBox(height: 30),
              Text(
                slide.heading ?? '',
                textAlign: TextAlign.center,
                style: _bodyStyle.copyWith(fontSize: 96, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 36),
              Container(
                width: 150,
                height: 6,
                decoration: BoxDecoration(color: theme.accent, borderRadius: BorderRadius.circular(6)),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        if (showHeading && slide.heading != null)
          Positioned(
            top: 40,
            left: 110,
            right: 110,
            child: Text(
              slide.heading!.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _kicker(22),
            ),
          ),
        Positioned.fill(
          child: Padding(
            // Same room the projector page leaves for the overlays.
            padding: EdgeInsets.fromLTRB(
              _margin,
              95, // 10.5 % of 900, as on the projector page
              joinUrl == null ? _margin : 240,
              switch ((notice != null, comment != null)) {
                (true, true) => 333,
                (false, true) => 243,
                (true, false) => 144,
                _ => 95,
              },
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = _fit(slide.text, constraints.biggest, 99 * scale);
                return Center(
                  child: Text(
                    slide.text,
                    textAlign: TextAlign.center,
                    style: _bodyStyle.copyWith(fontSize: size),
                  ),
                );
              },
            ),
          ),
        ),
        if (slide.label != null)
          Positioned(
            right: joinUrl == null ? 80 : 215,
            bottom: notice == null ? 34 : 117,
            child: Text(slide.label!.toUpperCase(), style: _kicker(20)),
          ),
      ],
    );
  }

  /// The largest size at which [text] fits [box], like the projector's own
  /// bisection.
  double _fit(String text, Size box, double max) {
    var lo = 14.0, hi = max;
    final painter = TextPainter(textDirection: TextDirection.ltr, textAlign: TextAlign.center);
    for (var i = 0; i < 12; i++) {
      final mid = (lo + hi) / 2;
      painter.text = TextSpan(text: text, style: _bodyStyle.copyWith(fontSize: mid));
      painter.layout(maxWidth: box.width);
      final fits = painter.height <= box.height && !_overflowsWidth(painter, box.width);
      if (fits) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    painter.dispose();
    return lo;
  }

  /// A single word wider than the box (a long name on a huge size) is the
  /// one way text overflows sideways.
  bool _overflowsWidth(TextPainter painter, double width) =>
      painter.computeLineMetrics().any((line) => line.width > width + 0.5);

  Widget _join(String url) {
    return Positioned(
      right: 48,
      bottom: notice == null ? 36 : 126,
      width: 153,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(data: url, padding: EdgeInsets.zero),
            const SizedBox(height: 6),
            const Text(
              'Escanea para comentar',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF111111), fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notice(String text) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 80, vertical: 22),
        decoration: BoxDecoration(
          color: const Color(0xD6000000),
          border: Border(top: BorderSide(color: theme.accent, width: 5)),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 34)),
      ),
    );
  }

  Widget _comment(AudienceComment comment) {
    return Positioned(
      left: 64,
      bottom: notice == null ? 45 : 135,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: Container(
          padding: const EdgeInsets.fromLTRB(26, 20, 26, 22),
          decoration: BoxDecoration(
            color: const Color(0xF5FFFFFF),
            borderRadius: BorderRadius.circular(18),
            border: Border(left: BorderSide(color: theme.accent, width: 8)),
            boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 40, offset: Offset(0, 12))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                comment.name.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF555555),
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(comment.text, style: const TextStyle(color: Color(0xFF111111), fontSize: 31, height: 1.3)),
            ],
          ),
        ),
      ),
    );
  }
}
