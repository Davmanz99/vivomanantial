import 'package:flutter/material.dart';

import '../../core/utils/date_utils.dart';

/// Calendar-icon button that opens a month/year picker and reports the
/// chosen [MonthYear] via [onChanged], or `null` when cleared. Meant to sit
/// next to a text search field as an independent way to narrow a dated list.
class MonthYearFilterButton extends StatelessWidget {
  const MonthYearFilterButton({
    required this.availableYears,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<int> availableYears;
  final MonthYear? selected;
  final ValueChanged<MonthYear?> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isActive = selected != null;
    return IconButton(
      tooltip: 'Filtrar por mes y año',
      style: IconButton.styleFrom(
        backgroundColor:
            isActive ? colorScheme.primaryContainer : colorScheme.surfaceContainerHighest,
        foregroundColor: isActive ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
      ),
      icon: const Icon(Icons.calendar_month),
      onPressed: availableYears.isEmpty
          ? null
          : () async {
              final result = await showDialog<_PickerResult>(
                context: context,
                builder: (_) =>
                    _MonthYearPickerDialog(availableYears: availableYears, initial: selected),
              );
              if (result == null) return;
              onChanged(result.value);
            },
    );
  }
}

/// Wraps the dialog's pop value so a `null` selection (explicit "quitar
/// filtro") can be told apart from a `null` result from the dialog being
/// dismissed without a choice.
class _PickerResult {
  const _PickerResult(this.value);
  final MonthYear? value;
}

class _MonthYearPickerDialog extends StatefulWidget {
  const _MonthYearPickerDialog({required this.availableYears, required this.initial});

  final List<int> availableYears;
  final MonthYear? initial;

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int _year = widget.initial?.year ?? widget.availableYears.last;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filtrar por mes y año'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              children: widget.availableYears.map((year) {
                return ChoiceChip(
                  label: Text('$year'),
                  selected: _year == year,
                  onSelected: (_) => setState(() => _year = year),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: List.generate(12, (i) {
                final month = i + 1;
                final name = spanishMonths[i];
                final isSelected = widget.initial?.month == month && widget.initial?.year == _year;
                return ChoiceChip(
                  label: Text('${name[0].toUpperCase()}${name.substring(1)}'),
                  selected: isSelected,
                  onSelected: (_) =>
                      Navigator.of(context).pop(_PickerResult(MonthYear(month, _year))),
                );
              }),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.initial != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop(const _PickerResult(null)),
            child: const Text('Quitar filtro'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
