import 'package:flutter/material.dart';

/// A page header (title, search box, filters) above a scrolling [body].
///
/// At normal text sizes the header stays put, as it always has. Once the
/// text is enlarged — the "Ampliar toda la app" sizes — the header alone
/// can be taller than the screen, which would leave the list no room at
/// all; from there on it scrolls away with the list instead, and comes back
/// when scrolling up.
class ScrollAwayHeader extends StatelessWidget {
  const ScrollAwayHeader({super.key, required this.header, required this.body});

  /// Text scale above which the header stops being fixed. At the normal
  /// slider maximum (1.4) a fixed header still leaves room for the list on
  /// a phone; much beyond it, it doesn't.
  static const double scrollingFromTextScale = 1.15;

  final Widget header;

  /// Fills the rest of the page. Lists in it should use the default
  /// (primary) scroll controller, so they scroll together with the header.
  final Widget body;

  static bool headerScrolls(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(100) / 100 > scrollingFromTextScale;

  @override
  Widget build(BuildContext context) {
    if (!headerScrolls(context)) {
      return Column(children: [header, Expanded(child: body)]);
    }

    return NestedScrollView(
      floatHeaderSlivers: true,
      headerSliverBuilder: (context, _) => [SliverToBoxAdapter(child: header)],
      body: body,
    );
  }
}

/// Centres [child] when it fits and lets it scroll when it doesn't — for
/// the empty and intro messages, which at enlarged text sizes can be taller
/// than the space left for them.
class ScrollableCenter extends StatelessWidget {
  const ScrollableCenter({super.key, required this.child, this.padding = EdgeInsets.zero});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight.isFinite
                ? (constraints.maxHeight - padding.vertical).clamp(0.0, double.infinity)
                : 0,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// Gives [child] at least the height it is offered — so a card meant to fill
/// the space still does — but lets it scroll once its content is taller,
/// as it can be at the enlarged sizes.
class FillOrScroll extends StatelessWidget {
  const FillOrScroll({super.key, required this.child, this.padding = EdgeInsets.zero});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight.isFinite
                ? (constraints.maxHeight - padding.vertical).clamp(0.0, double.infinity)
                : 0,
          ),
          child: child,
        ),
      ),
    );
  }
}
