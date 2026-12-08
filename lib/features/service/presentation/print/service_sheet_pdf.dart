import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/service_item.dart';
import '../../domain/passage_reference.dart';
import '../../domain/service_sheet.dart';

/// Builds the printed order of service.
///
/// The whole reason this exists: a leader who would rather not stand up with
/// a phone should be able to walk in with a sheet of paper that needs
/// nothing else — no app, no battery, and no Bible open in the other hand.
/// So every citation the outline names is printed with its verses under it.
Future<Uint8List> buildServiceSheetPdf({
  required List<ServiceItem> items,
  required DateTime date,
  String? heading,
}) async {
  final document = pw.Document(title: heading ?? 'Orden del culto');

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(48, 44, 48, 44),
      // Repeated on every sheet, so a two-page order cannot be picked up in
      // the wrong order after being set down.
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 12),
        child: pw.Text(
          '${context.pageNumber} / ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
        ),
      ),
      build: (context) => [
        _header(heading ?? 'Orden del culto', date),
        pw.SizedBox(height: 18),
        for (var index = 0; index < items.length; index++) _point(items[index], index + 1),
      ],
    ),
  );

  return document.save();
}

// Written out rather than formatted with `intl`: the app never initialises
// its locale data, and `DateFormat(..., 'es')` throws without it.
const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

pw.Widget _header(String heading, DateTime date) {
  final formatted = '${date.day} de ${_months[date.month - 1]} de ${date.year}';

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        _print(heading),
        style: pw.TextStyle(fontSize: 19, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 3),
      pw.Text(
        _print(formatted),
        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
      ),
      pw.SizedBox(height: 10),
      pw.Divider(height: 1, color: PdfColors.grey400),
    ],
  );
}

/// One point of the service: its number and title, the outline with the
/// verses set under the lines that cite them, and then the passages that are
/// going to be read out.
pw.Widget _point(ServiceItem item, int position) {
  final lines = sheetLines(item);

  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 16),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: 22,
              child: pw.Text(
                '$position.',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Expanded(
              child: pw.Text(
                _print(item.title),
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ],
        ),
        for (final line in lines) ..._outlineLine(line),
        // A point that *is* a passage prints its verse; a hymn's stanzas
        // stay off the sheet, which is a running order rather than a
        // songbook, and twelve of them would bury it.
        if (item.kind == ServiceItemKind.verse)
          for (final block in item.slides) _passage(block),
      ],
    ),
  );
}

List<pw.Widget> _outlineLine(SheetLine line) {
  final text = line.text.trim();

  return [
    // A blank line in the outline is a blank line on the sheet: it is how
    // whoever wrote it separated one point from the next.
    if (text.isEmpty && line.citations.isEmpty)
      pw.SizedBox(height: 6)
    else if (text.isNotEmpty)
      pw.Padding(
        padding: const pw.EdgeInsets.only(left: 22, top: 4),
        child: pw.Text(_print(text), style: const pw.TextStyle(fontSize: 11)),
      ),
    for (final citation in line.citations)
      pw.Padding(
        padding: const pw.EdgeInsets.fromLTRB(34, 4, 8, 4),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (citation.label != null) _reference(citation.label!),
            pw.Text(
              _print(citation.text),
              textAlign: pw.TextAlign.justify,
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey800,
                lineSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
  ];
}

/// The reference above a quoted passage: the book in bold, the chapter and
/// verses in italic.
///
/// Set apart from the verse rather than run into it, so a sheet full of
/// passages can be scanned for the one being read out without reading any of
/// them. It also lets the verse itself stay in plain roman — a page of
/// italics is harder to read than a page of text, which is the opposite of
/// what a printed sheet is for.
pw.Widget _reference(String label) {
  final parts = splitReferenceLabel(label);

  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 1),
    child: pw.RichText(
      text: pw.TextSpan(
        style: const pw.TextStyle(fontSize: 9.5),
        children: [
          pw.TextSpan(
            text: _print(parts.book),
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          if (parts.numbers.isNotEmpty)
            pw.TextSpan(
              text: ' ${parts.numbers}',
              style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
            ),
        ],
      ),
    ),
  );
}

/// A passage that is a point of the order in its own right — printed with
/// its reference, since on paper it has no heading of its own.
pw.Widget _passage(ServiceBlock passage) {
  return pw.Padding(
    padding: const pw.EdgeInsets.fromLTRB(22, 6, 0, 2),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (passage.label != null) _reference(passage.label!),
        pw.SizedBox(height: 2),
        pw.Text(
          _print(passage.text),
          textAlign: pw.TextAlign.justify,
          style: const pw.TextStyle(fontSize: 10, lineSpacing: 1.4),
        ),
      ],
    ),
  );
}

/// Replaces the typographic characters the app uses on screen with ones the
/// PDF standard fonts can actually draw.
///
/// Those fonts cover Latin-1, which has every Spanish accent but none of the
/// curly quotes, em dashes or ellipses that the content is written with. An
/// unmapped glyph prints as a blank, so a verse could quietly lose its
/// punctuation on the one output that cannot be corrected afterwards.
String _print(String value) {
  return value
      .replaceAll('—', '-')
      .replaceAll('–', '-')
      .replaceAll('…', '...')
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('‘', "'")
      .replaceAll('’', "'");
}
