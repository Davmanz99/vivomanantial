import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// A rounded, softly tinted square holding an icon — the leading element of
/// every navigation row and list item. [color] defaults to the theme's
/// primary so tiles keep following whichever palette is selected.
class IconTile extends StatelessWidget {
  const IconTile({
    required this.icon,
    this.color,
    this.size = 44,
    super.key,
  });

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: Icon(icon, size: size * 0.5, color: tint),
    );
  }
}

/// The number counterpart of [IconTile] — used for hymn numbers, where the
/// list's leading element is a figure rather than a glyph.
class NumberTile extends StatelessWidget {
  const NumberTile({
    required this.label,
    this.color,
    this.size = 44,
    super.key,
  });

  final String label;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tint),
      ),
    );
  }
}
