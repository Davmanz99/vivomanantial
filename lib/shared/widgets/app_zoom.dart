import 'package:flutter/material.dart';

/// Makes the whole app [size] times bigger, on any screen.
///
/// Two levers, used in this order:
///
/// 1. **Zoom the interface.** The app is told the screen is smaller than it
///    really is and the result is stretched back over the real screen, so
///    text, icons, buttons and spacing all grow together and every row keeps
///    the proportions it was designed with. On a 10" tablet (≈800 dp across)
///    a zoom of 2 lays every screen out exactly as on a 400 dp phone. The
///    stretch is a transform, not a bitmap: nothing turns blurry.
/// 2. **Enlarge the text** for whatever is left. The zoom stops once the
///    layout would be narrower than [minLayoutWidth] — narrower than any
///    phone the screens were designed for — and from there on only the text
///    keeps growing, so that 5x means five times larger type on a phone too.
class AppZoom extends StatelessWidget {
  const AppZoom({super.key, required this.size, required this.child});

  /// Narrowest the app is ever asked to lay itself out in.
  static const double minLayoutWidth = 360;

  /// How much bigger everything should be than normal; 1 leaves the app as
  /// it is.
  final double size;
  final Widget child;

  /// The part of [size] applied as interface zoom on a screen of
  /// [screen]. Measured on the shortest side so turning the tablet doesn't
  /// change the size of everything.
  static double zoomFor(double size, Size screen) {
    if (screen.isEmpty || size <= 1) return 1;
    final max = screen.shortestSide / minLayoutWidth;
    return size.clamp(1.0, max < 1 ? 1.0 : max);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final zoom = zoomFor(size, media.size);
    final extraText = size <= 1 ? 1.0 : size / zoom;
    if (zoom == 1 && extraText == 1) return child;

    final layoutSize = media.size / zoom;
    final textScaler = extraText == 1
        ? media.textScaler
        : TextScaler.linear(media.textScaler.scale(1) * extraText);

    final zoomed = MediaQuery(
      data: media.copyWith(
        size: layoutSize,
        textScaler: textScaler,
        // The insets are in the same shrunken units, or the status bar, the
        // gesture pill and the keyboard would be over-padded.
        padding: media.padding / zoom,
        viewPadding: media.viewPadding / zoom,
        viewInsets: media.viewInsets / zoom,
        systemGestureInsets: media.systemGestureInsets / zoom,
        // Images then pick the higher-resolution variant they'll be
        // stretched to.
        devicePixelRatio: media.devicePixelRatio * zoom,
      ),
      child: child,
    );
    if (zoom == 1) return zoomed;

    // Pinned to the real screen size: the splash puts the app in a `Stack`,
    // whose loose constraints would otherwise let the FittedBox settle at
    // the shrunken layout size and leave the app in a corner.
    return SizedBox(
      width: media.size.width,
      height: media.size.height,
      child: FittedBox(
        fit: BoxFit.fill,
        alignment: Alignment.topLeft,
        child: SizedBox(width: layoutSize.width, height: layoutSize.height, child: zoomed),
      ),
    );
  }
}
