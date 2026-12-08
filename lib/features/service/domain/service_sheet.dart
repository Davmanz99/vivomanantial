import 'entities/service_item.dart';
import 'passage_reference.dart';

/// One line of a printed sheet: the outline text as it was written, and the
/// verses that line cites, ready to be set underneath it.
class SheetLine {
  const SheetLine({required this.text, this.citations = const []});

  final String text;

  /// The blocks whose citations appear in [text], in the order they were
  /// written. Empty for a line that cites nothing.
  final List<ServiceBlock> citations;
}

/// Turns a point's notes into the lines of the printed sheet.
///
/// Verses are placed under the line that mentions them rather than spliced
/// into the middle of the sentence: an outline reads as a list, and a
/// paragraph broken open by four lines of scripture stops being one. This is
/// the layout of every sermon sheet that has ever been typed by hand.
///
/// A citation the app could not resolve is simply left in the line, which is
/// how it would have been written on paper anyway.
List<SheetLine> sheetLines(ServiceItem item) {
  final notes = item.notes;
  if (notes == null || notes.trim().isEmpty) return const [];

  return [
    for (final line in notes.split('\n'))
      SheetLine(
        text: line,
        citations: [
          for (final label in _labelsIn(line))
            if (item.citationText(label) case final text?) ServiceBlock(label: label, text: text),
        ],
      ),
  ];
}

/// The canonical labels cited in [line], without repeats — a line that says
/// "Efesios 2:8" twice needs the verse printed once.
List<String> _labelsIn(String line) {
  final labels = <String>[];
  for (final match in findPassageReferences(line)) {
    final label = match.reference.label;
    if (!labels.contains(label)) labels.add(label);
  }
  return labels;
}
