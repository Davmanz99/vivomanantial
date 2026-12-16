import 'package:flutter/material.dart';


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
