import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/empty_search_results.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../domain/entities/hymn.dart';
import '../../domain/hymn_search.dart';

/// The hymn picker, opened from the pill at the top of the reader.
///
/// The Bible's chapter picker can be a bare grid of numbers because a chapter
/// has no name; a hymn does, and it is usually the only thing the singer
/// remembers. So this lists number *and* title, and searches both — typing a
/// number jumps straight to it, typing "santo" finds it by name, and a
/// phrase of the lyrics finds the hymn that sings it.
class HymnPickerSheet extends StatefulWidget {
  const HymnPickerSheet({required this.hymns, required this.currentNumber, super.key});

  final List<Hymn> hymns;
  final int currentNumber;

  /// Returns the chosen hymn number, or `null` if the sheet was dismissed.
  static Future<int?> show(
    BuildContext context, {
    required List<Hymn> hymns,
    required int currentNumber,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => HymnPickerSheet(hymns: hymns, currentNumber: currentNumber),
    );
  }

  @override
  State<HymnPickerSheet> createState() => _HymnPickerSheetState();
}

class _HymnPickerSheetState extends State<HymnPickerSheet> {
  final _controller = TextEditingController();
  late final _search = HymnSearch(widget.hymns);
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<HymnSearchResult> get _results => _search.search(_query);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final results = _results;

    return SafeArea(
      child: Padding(
        // Lifts the sheet above the keyboard the search field brings up.
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Himnario',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.hymns.length} himnos de alabanza y adoración',
                      style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 14),
                    SearchField(
                      controller: _controller,
                      hintText: 'Número, título o una frase...',
                      onChanged: (value) => setState(() => _query = value.trim()),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: results.isEmpty
                    ? EmptySearchResults(query: _query)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final result = results[index];
                          final hymn = result.hymn;
                          return _HymnCell(
                            hymn: hymn,
                            matchedLine: result.matchedLine,
                            isCurrent: hymn.number == widget.currentNumber,
                            onTap: () => Navigator.of(context).pop(hymn.number),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HymnCell extends StatelessWidget {
  const _HymnCell({
    required this.hymn,
    required this.isCurrent,
    required this.onTap,
    this.matchedLine,
  });

  final Hymn hymn;
  final String? matchedLine;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: isCurrent ? colorScheme.primary.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Text(
                  hymn.number.toString().padLeft(3, '0'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isCurrent ? colorScheme.primary : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hymn.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                        height: 1.25,
                        color: isCurrent ? colorScheme.primary : colorScheme.onSurface,
                      ),
                    ),
                    if (matchedLine != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '«$matchedLine»',
                        style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              if (isCurrent) Icon(Icons.check, size: 18, color: colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
