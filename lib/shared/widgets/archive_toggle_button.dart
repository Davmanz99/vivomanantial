import 'package:flutter/material.dart';

/// History-icon button that switches a dated list between the current
/// curriculum and the archive of past years. Sits next to the search field,
/// mirroring [MonthYearFilterButton], because both narrow the same list.
///
/// Disabled when [archivedCount] is zero: with nothing to look back at, an
/// enabled control would only promise a view that turns out empty.
class ArchiveToggleButton extends StatelessWidget {
  const ArchiveToggleButton({
    required this.showingArchive,
    required this.archivedCount,
    required this.onChanged,
    super.key,
  });

  final bool showingArchive;
  final int archivedCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: showingArchive
          ? 'Volver al temario actual'
          : 'Ver clases pasadas ($archivedCount)',
      style: IconButton.styleFrom(
        backgroundColor:
            showingArchive ? colorScheme.primaryContainer : colorScheme.surfaceContainerHighest,
        foregroundColor:
            showingArchive ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
      ),
      icon: const Icon(Icons.history),
      onPressed: archivedCount == 0 ? null : () => onChanged(!showingArchive),
    );
  }
}
