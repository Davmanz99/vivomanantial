import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// A small uppercase pill labelling what kind of content a row holds
/// ("TEMARIO", "EXPOSITOR"). Tinted from [color], which defaults to primary.
class CategoryTag extends StatelessWidget {
  const CategoryTag({required this.label, this.color, super.key});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: tint,
        ),
      ),
    );
  }
}

/// The list row shared by every browsable screen: an optional leading tile,
/// an optional category tag, a bold title, a muted subtitle and a trailing
/// chevron. Replaces the assorted `Card` + `ListTile` pairs each list used
/// to build by hand, so rows line up across the app.
class ContentRow extends StatelessWidget {
  const ContentRow({
    required this.title,
    required this.onTap,
    this.leading,
    this.subtitle,
    this.tag,
    this.tagColor,
    this.trailing,
    super.key,
  });

  final String title;
  final VoidCallback onTap;
  final Widget? leading;
  final String? subtitle;
  final String? tag;
  final Color? tagColor;

  /// Sits between the text and the chevron — used for at-a-glance status
  /// such as a book's reading progress bar.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (tag != null) ...[
                      CategoryTag(label: tag!, color: tagColor),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (trailing != null) ...[trailing!, const SizedBox(width: 8)],
              Icon(Icons.chevron_right, size: 20, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tappable field styled like a search input but which opens a dialog
/// instead of accepting inline text — used where the screen searches through
/// a modal (hymn number, Bible chapter) yet should still present the
/// prominent search bar the design calls for.
class SearchTrigger extends StatelessWidget {
  const SearchTrigger({required this.hintText, required this.onTap, super.key});

  final String hintText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: AppTheme.panelBackground(colorScheme),
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Icon(Icons.search, size: 20, color: colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hintText,
                  style: TextStyle(fontSize: 14, color: colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
