import 'package:flutter/material.dart';

import '../../../../shared/widgets/scroll_away_header.dart';

/// The shape every timed game screen shares: the HUD on top, the play area
/// in the middle, the answer buttons pinned to the foot.
///
/// At normal text sizes that is exactly the layout it always was. At the
/// enlarged app sizes the HUD and the buttons alone can be taller than the
/// screen, leaving the play area no room; there the whole screen becomes
/// one scrolling column instead, buttons included.
class AdaptiveGameLayout extends StatelessWidget {
  const AdaptiveGameLayout({
    super.key,
    required this.top,
    required this.middle,
    required this.bottom,
  });

  final Widget top;

  /// Builds the play area. [scrollsWhole] says whether the page itself is
  /// scrolling: when it is, the middle must not scroll on its own — see
  /// [list] — and is laid out at its natural height.
  final Widget Function(bool scrollsWhole) middle;
  final Widget bottom;

  static bool scrollsWhole(BuildContext context) => ScrollAwayHeader.headerScrolls(context);

  /// A play area made of [children]: its own scrolling list in the normal
  /// layout, plain stacked content inside the page's scroll otherwise.
  static Widget list({
    required bool scrollsWhole,
    required EdgeInsetsGeometry padding,
    required List<Widget> children,
  }) {
    if (!scrollsWhole) return ListView(padding: padding, children: children);
    return Padding(
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!scrollsWhole(context)) {
      return Column(children: [top, Expanded(child: middle(false)), bottom]);
    }
    return ListView(children: [top, middle(true), bottom]);
  }
}
