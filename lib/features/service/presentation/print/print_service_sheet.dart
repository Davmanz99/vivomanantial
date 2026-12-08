import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../domain/entities/service_item.dart';
import 'service_sheet_pdf.dart';

/// Hands the sheet over as a PDF file to keep or to send.
///
/// Separate from printing on purpose: most of the time the sheet does not go
/// to a printer at the moment it is made — it gets saved for Sunday, or sent
/// to whoever is preaching. Making that go through the print dialog would
/// mean choosing "imprimir a PDF" to obtain a file, which is a step nobody
/// should have to know about.
Future<void> downloadServiceSheet(
  BuildContext context, {
  required List<ServiceItem> items,
  String? heading,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final date = DateTime.now();

  try {
    final bytes = await buildServiceSheetPdf(items: items, date: date, heading: heading);

    await Printing.sharePdf(bytes: bytes, filename: sheetFilename(heading, date));
  } catch (error) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('No se pudo generar el PDF: $error')),
    );
  }
}

/// Names the file after what it holds and the day it is for, so a folder of
/// them stays readable: `orden-del-culto-2026-08-09.pdf`.
String sheetFilename(String? heading, DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '${_slug(heading ?? 'orden del culto')}-${date.year}-$month-$day.pdf';
}

/// Reduces a title to something every filesystem accepts: no accents, no
/// spaces, no punctuation a Windows share would reject.
String _slug(String value) {
  const accented = 'áéíóúüñÁÉÍÓÚÜÑ';
  const plain = 'aeiouunAEIOUUN';

  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    final index = accented.indexOf(char);
    buffer.write(index < 0 ? char : plain[index]);
  }

  final slug = buffer
      .toString()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  // A point titled only with punctuation would otherwise produce a file
  // called ".pdf", which some pickers refuse to show at all.
  return slug.isEmpty ? 'hoja' : slug;
}
