import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/accessible_style.dart';

/// A full-width, solid button with a huge label.
///
/// Labels wrap instead of being cut with an ellipsis: a truncated word is
/// exactly the kind of thing someone with low vision can't guess back.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.subtitle,
    this.outlined = false,
    this.selected = false,
    this.center = false,
    this.singleLine = false,
    this.minHeight,
    this.labelScale = 1,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onPressed;

  /// Drawn as an outline in the text colour rather than a solid block, for
  /// the secondary choices sharing a screen with a primary one.
  final bool outlined;

  /// Adds a big check mark, for picking one option out of several.
  final bool selected;
  final bool center;

  /// Shrinks the label to stay on one line, and within the button's height,
  /// instead of wrapping — only for short, fixed words in tight slots
  /// ("Siguiente", a keypad digit), where a word broken in half would be
  /// worse than a slightly smaller one.
  final bool singleLine;

  /// Overrides the usual minimum height, for keys that share out a fixed
  /// area (the hymn keypad) instead of scrolling.
  final double? minHeight;

  /// Multiplies the label size — a lone keypad digit can be far bigger than
  /// a sentence.
  final double labelScale;

  Widget _maybeFitted(Widget text) =>
      singleLine ? FittedBox(fit: BoxFit.scaleDown, child: text) : text;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);
    final enabled = onPressed != null;
    final fill = outlined ? style.background : style.accent;
    final ink = outlined ? style.text : style.onAccent;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(style.radius),
      side: BorderSide(color: outlined ? style.text : style.accent, width: style.border),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: subtitle == null ? label : '$label. $subtitle',
      excludeSemantics: true,
      child: Opacity(
        // Dimmed but still readable: hiding a disabled button would make the
        // layout jump, and making it faint would make it illegible.
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: fill,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight ?? style.buttonHeight),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: style.gutter,
                  vertical: style.gap * 0.8,
                ),
                child: Row(
                  mainAxisAlignment: center ? MainAxisAlignment.center : MainAxisAlignment.start,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: style.icon, color: ink),
                      SizedBox(width: style.gap),
                    ],
                    Flexible(
                      child: _maybeFitted(Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment:
                            center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            textAlign: center ? TextAlign.center : TextAlign.start,
                            maxLines: singleLine ? 1 : null,
                            style: TextStyle(
                              fontSize: style.label * labelScale,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                              color: ink,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              textAlign: center ? TextAlign.center : TextAlign.start,
                              style: TextStyle(
                                fontSize: style.small,
                                height: 1.2,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                        ],
                      )),
                    ),
                    if (selected) ...[
                      SizedBox(width: style.gap),
                      Icon(Icons.check_circle, size: style.icon, color: ink),
                    ],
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

/// The frame of every large-print screen: a giant "Volver" button, the
/// screen's name, the content, and an optional fixed bar at the foot.
class BigPage extends StatelessWidget {
  const BigPage({
    super.key,
    required this.title,
    required this.body,
    this.bottom,
    this.showBack = true,
  });

  final String title;
  final Widget body;
  final Widget? bottom;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);

    final screen = MediaQuery.sizeOf(context);
    // Capped by the width so a long single word ("Lamentaciones") never has
    // to be broken in half to fit.
    final titleSize = style.title.clamp(0.0, screen.width * 0.075);
    final showBackLabel = screen.width > style.label * 11;

    return Scaffold(
      backgroundColor: style.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(style.gutter, style.gap, style.gutter, style.gap),
              // The header and the foot bar give way before the text does:
              // at the largest size on a tablet on its side they would
              // otherwise leave no room for the page itself.
              child: ShrinkToFit(
                maxHeight: screen.height * 0.2,
                child: Row(
                  children: [
                    if (showBack) ...[
                      _BackButton(style: style, showLabel: showBackLabel),
                      SizedBox(width: style.gap),
                    ],
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: style.titleStyle().copyWith(fontSize: titleSize),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // A solid rule rather than a hairline, so the edge of the
            // scrolling area is obvious.
            Container(height: style.border, color: style.text),
            Expanded(child: body),
            if (bottom != null) ...[
              Container(height: style.border, color: style.text),
              Padding(
                padding: EdgeInsets.all(style.gap),
                child: ShrinkToFit(
                  maxHeight: screen.height * 0.16,
                  alignment: Alignment.center,
                  child: bottom!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Scales [child] down, as a whole, when it would be taller than
/// [maxHeight] — never up. The child is laid out at the full available
/// width, so it wraps exactly as it would without this.
class ShrinkToFit extends StatelessWidget {
  const ShrinkToFit({
    super.key,
    required this.maxHeight,
    required this.child,
    this.alignment = Alignment.centerLeft,
  });

  final double maxHeight;
  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight.clamp(0.0, constraints.maxHeight)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: alignment,
            child: SizedBox(width: constraints.maxWidth, child: child),
          ),
        );
      },
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.style, required this.showLabel});

  final AccessibleStyle style;

  /// Icon only on a narrow screen, where the word would crowd out the title.
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Volver',
      excludeSemantics: true,
      child: Material(
        color: style.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(style.radius),
          side: BorderSide(color: style.text, width: style.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.canPop() ? context.pop() : context.go('/'),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: style.buttonHeight * 0.9),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: style.gap),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back_rounded, size: style.icon, color: style.text),
                  if (showLabel) ...[
                    SizedBox(width: style.gap * 0.4),
                    Text(
                      'Volver',
                      style: TextStyle(
                        fontSize: style.small * 1.1,
                        fontWeight: FontWeight.w900,
                        color: style.text,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A scrolling list of big tiles laid out in as many columns as fit
/// [minTileWidth] — one on a phone, two or more on a tablet on its side.
///
/// Rows size to their tallest tile instead of forcing a fixed aspect ratio,
/// so a label that wraps to two lines is never clipped.
class BigGrid extends StatelessWidget {
  const BigGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.minTileWidth,
    this.header,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double minTileWidth;

  /// Scrolls with the tiles, above them.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final usable = constraints.maxWidth - style.gutter * 2;
        final columns = ((usable + style.gap) / (minTileWidth + style.gap)).floor().clamp(1, 12);
        final rows = (itemCount / columns).ceil();
        final extra = header == null ? 0 : 1;

        return Scrollbar(
          child: ListView.builder(
            padding:
                EdgeInsets.fromLTRB(style.gutter, style.gutter, style.gutter, style.gutter * 2),
            itemCount: rows + extra,
            itemBuilder: (context, row) {
              if (header != null && row == 0) return header!;
              final first = (row - extra) * columns;

              return Padding(
                padding: EdgeInsets.only(bottom: style.gap),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var column = 0; column < columns; column++) ...[
                        if (column > 0) SizedBox(width: style.gap),
                        Expanded(
                          child: first + column < itemCount
                              ? itemBuilder(context, first + column)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
