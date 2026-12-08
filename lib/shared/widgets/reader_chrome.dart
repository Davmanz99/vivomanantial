import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// The centred selector at the top of a reader: a tappable pill that opens
/// the picker, flanked by the step-through arrows.
///
/// Shared by the Bible reader (chapters) and the hymn reader (hymns) so both
/// are navigated the same way — reading a hymnal straight through used to
/// mean going back to the list between every hymn.
class ReaderNavigator extends StatelessWidget {
  const ReaderNavigator({
    required this.label,
    required this.icon,
    required this.onTapLabel,
    required this.onPrevious,
    required this.onNext,
    required this.previousTooltip,
    required this.nextTooltip,
    super.key,
  });

  final String label;

  /// The glyph inside the pill — what the reader is stepping through.
  final IconData icon;

  final VoidCallback onTapLabel;

  /// `null` greys the arrow out: at the first chapter, or the last hymn,
  /// there is nowhere to step to.
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  final String previousTooltip;
  final String nextTooltip;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          tooltip: previousTooltip,
          onPressed: onPrevious,
        ),
        Flexible(child: _ReaderPill(label: label, icon: icon, onTap: onTapLabel)),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          tooltip: nextTooltip,
          onPressed: onNext,
        ),
      ],
    );
  }
}

/// The tappable label at the top of a reader.
class _ReaderPill extends StatelessWidget {
  const _ReaderPill({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: AppTheme.panelBackground(colorScheme),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 17, color: colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// The centred title block that opens the content itself: an optional
/// uppercase eyebrow saying what is being read, the heading, and a muted line
/// of context under it.
///
/// Shared by every reader — chapter, hymn, lesson and Expositor class — so
/// the screens read as one app. It is also what lets the app bar carry only
/// the app's name: the title people actually need sits with the text, at a
/// size that survives a long lesson name instead of being cut off with an
/// ellipsis up in the bar.
class ReaderTitle extends StatelessWidget {
  const ReaderTitle({
    required this.title,
    this.eyebrow,
    this.subtitle,
    super.key,
  });

  final String title;

  /// What kind of content this is ("Temario", "Expositor"). The readers that
  /// name themselves in their own heading — a chapter, a hymn — leave it off.
  final String? eyebrow;

  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        if (eyebrow != null) ...[
          Text(
            eyebrow!.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            height: 1.2,
            letterSpacing: -0.5,
            color: colorScheme.onSurface,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// The reading-comfort strip under the navigator: text smaller / larger,
/// followed by whatever the screen adds — marking a chapter read and the
/// narration in the Bible, saving and sharing everywhere else.
///
/// Shared so every screen puts the same controls in the same place, and so
/// resizing the text is one gesture away from the text itself rather than up
/// in the app bar.
class ReaderToolbar extends StatelessWidget {
  const ReaderToolbar({
    this.onIncrease,
    this.onDecrease,
    this.actions = const [],
    super.key,
  });

  /// Left off by a strip that sits on a screen whose zoom already lives in
  /// another toolbar — the apuntes editor under a lesson is sized by the
  /// lesson's own controls, and two zooms on one screen would only compete.
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;

  /// Appended after the zoom controls, each behind its own divider.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget divider() => SizedBox(
          height: 22,
          child: VerticalDivider(
            width: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        );

    final slots = <Widget>[
      if (onDecrease != null)
        IconButton(
          icon: const Icon(Icons.text_decrease, size: 20),
          tooltip: 'Disminuir tamaño de texto',
          onPressed: onDecrease,
        ),
      if (onIncrease != null)
        IconButton(
          icon: const Icon(Icons.text_increase, size: 22),
          tooltip: 'Aumentar tamaño de texto',
          onPressed: onIncrease,
        ),
      ...actions,
    ];

    // Shrinks as a whole rather than spilling off the edge when the app is
    // set to a very large size: the buttons are only useful all together.
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppTheme.panelBackground(colorScheme),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < slots.length; index++) ...[
                if (index > 0) divider(),
                slots[index],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
