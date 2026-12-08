import 'package:flutter/material.dart';

import 'painted_wordmark.dart';

/// Holds the app behind a splash while the name paints itself in, then fades
/// away and never comes back for the rest of the session.
///
/// Sits above the router rather than being a route of its own, so deep links —
/// a daily reminder opening a verse, a restored navigation stack — still land
/// where they were pointed: the destination is already built underneath while
/// the splash plays.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.seedColor, required this.child});

  /// The palette the reader picked, so the splash matches the app it opens
  /// into instead of flashing a colour that appears nowhere else.
  final Color seedColor;

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  /// The brush stroke, over the first stretch of the timeline. What is left
  /// afterwards is a beat to read the finished name, and then the fade.
  late final Animation<double> _paint = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.62, curve: Curves.easeInOutCubic),
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.82, 1, curve: Curves.easeIn),
  );

  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(() {
      if (mounted) setState(() => _finished = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// A deep, low-lightness version of the seed, so white letters read on every
  /// palette — including the light ones, like Dorado.
  Color _shade(double lightness) =>
      HSLColor.fromColor(widget.seedColor).withLightness(lightness).toColor();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        // Dropped from the tree once it has played: while it is on screen it
        // also swallows taps, so an eager finger can't hit a button on the
        // page underneath before it is visible.
        if (!_finished)
          Positioned.fill(
            child: AbsorbPointer(
              child: FadeTransition(
                opacity: ReverseAnimation(_fade),
                child: _SplashCanvas(
                  top: _shade(0.26),
                  bottom: _shade(0.11),
                  progress: _paint,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SplashCanvas extends StatelessWidget {
  const _SplashCanvas({
    required this.top,
    required this.bottom,
    required this.progress,
  });

  final Color top;
  final Color bottom;
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Scaled to the narrowest phone rather than wrapped: the
                  // stroke only reads as one continuous movement on a single
                  // line.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: PaintedWordmark(
                      text: 'Vivo Manantial',
                      progress: progress.value,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _ProgressRule(value: progress.value),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The same progress the letters are showing, restated as a hairline under
/// them — enough for the screen to read as loading even in the first moments,
/// when barely a letter has been painted.
class _ProgressRule extends StatelessWidget {
  const _ProgressRule({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      height: 2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(1),
        ),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: value,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ),
    );
  }
}
