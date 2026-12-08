import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/verse_range.dart';

/// "¿Qué quieres escuchar?": the whole chapter, or a passage picked in two
/// taps on a grid of verse numbers — first where it starts, then where it
/// ends, with "hasta el final" offered first.
///
/// Numbers rather than a slider or a text field: a grid can be hit with an
/// imprecise finger at the enlarged sizes, and shows only verses that exist.
class VerseRangeSheet extends StatefulWidget {
  const VerseRangeSheet({
    required this.book,
    required this.chapter,
    required this.verseNumbers,
    this.from,
    super.key,
  });

  final String book;
  final int chapter;

  /// The chapter's verse numbers, in order.
  final List<int> verseNumbers;

  /// Opens straight on "¿hasta cuál?" from this verse — the verse sheet's
  /// "Escuchar desde aquí hasta…".
  final int? from;

  /// Returns the chosen passage, or `null` if the sheet was dismissed.
  static Future<VerseRange?> show(
    BuildContext context, {
    required String book,
    required int chapter,
    required List<int> verseNumbers,
    int? from,
  }) {
    return showModalBottomSheet<VerseRange>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => VerseRangeSheet(
        book: book,
        chapter: chapter,
        verseNumbers: verseNumbers,
        from: from,
      ),
    );
  }

  @override
  State<VerseRangeSheet> createState() => _VerseRangeSheetState();
}

class _VerseRangeSheetState extends State<VerseRangeSheet> {
  int? _from;

  @override
  void initState() {
    super.initState();
    _from = widget.from;
  }

  void _finish(int from, int to) => Navigator.of(context).pop<VerseRange>((from: from, to: to));

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final numbers = widget.verseNumbers;
    final from = _from;
    final choosingEnd = from != null;
    final options = choosingEnd ? numbers.where((n) => n >= from).toList() : numbers;

    final titleStyle = TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
      color: colorScheme.onSurface,
    );
    final hintStyle = TextStyle(fontSize: 14, color: colorScheme.onSurfaceVariant);

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            choosingEnd
                ? 'Desde el versículo $from, ¿hasta cuál?'
                : '${widget.book} ${widget.chapter}: ¿qué quieres escuchar?',
            style: titleStyle,
          ),
          const SizedBox(height: 14),
          if (choosingEnd)
            FilledButton.icon(
              onPressed: () => _finish(from, numbers.last),
              icon: const Icon(Icons.headphones_rounded),
              label: const Text('Hasta el final del capítulo'),
            )
          else
            FilledButton.icon(
              onPressed: () => _finish(numbers.first, numbers.last),
              icon: const Icon(Icons.headphones_rounded),
              label: const Text('Todo el capítulo'),
            ),
          const SizedBox(height: 14),
          Text(
            choosingEnd ? 'O toca el último versículo:' : 'O toca desde qué versículo:',
            style: hintStyle,
          ),
          if (choosingEnd && widget.from == null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _from = null),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Cambiar el primero'),
              ),
            ),
        ],
      ),
    );

    // Cells grow with the text, so "176" still fits at the enlarged sizes.
    final cellExtent = max(64.0, MediaQuery.textScalerOf(context).scale(15) * 2.6);
    final grid = SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: cellExtent,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1,
        ),
        itemCount: options.length,
        itemBuilder: (context, index) {
          final number = options[index];
          return _NumberCell(
            number: number,
            // The first verse stays marked while the last is chosen.
            isAnchor: number == from,
            onTap: () => choosingEnd ? _finish(from, number) : setState(() => _from = number),
          );
        },
      ),
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        // Header and grid scroll together: at the enlarged sizes the header
        // alone can fill the sheet.
        child: CustomScrollView(
          shrinkWrap: true,
          slivers: [
            SliverToBoxAdapter(child: header),
            grid,
          ],
        ),
      ),
    );
  }
}

class _NumberCell extends StatelessWidget {
  const _NumberCell({required this.number, required this.isAnchor, required this.onTap});

  final int number;
  final bool isAnchor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppTheme.radiusSmall);

    return Material(
      color: isAnchor ? colorScheme.primary : AppTheme.panelBackground(colorScheme),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: isAnchor
                ? null
                : Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isAnchor ? colorScheme.onPrimary : colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
