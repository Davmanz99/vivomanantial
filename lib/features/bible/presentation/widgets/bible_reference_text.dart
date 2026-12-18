import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/bible_reader_route.dart';
import '../../domain/bible_reference_parser.dart';

/// Renders [text] as-is, except any Bible reference it contains (e.g.
/// "Romanos 12:2") becomes a tappable link that opens that chapter in the
/// Bible reader. Falls back to plain text when no reference is recognized.
class BibleReferenceText extends StatefulWidget {
  const BibleReferenceText(this.text, {this.style, this.textAlign, this.onOpen, super.key});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// Where a reference opens, instead of the reader.
  final void Function(BibleReference reference)? onOpen;

  @override
  State<BibleReferenceText> createState() => _BibleReferenceTextState();
}

class _BibleReferenceTextState extends State<BibleReferenceText> {
  final List<TapGestureRecognizer> _recognizers = [];

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _openReference(BibleReference reference) {
    if (widget.onOpen case final open?) return open(reference);
    context.push(bibleReaderRoute(
      book: reference.book,
      chapter: reference.chapter,
      verse: reference.verse,
    ));
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();

    final matches = findBibleReferences(widget.text);
    if (matches.isEmpty) {
      return Text(widget.text, style: widget.style, textAlign: widget.textAlign);
    }

    final linkStyle = (widget.style ?? const TextStyle()).copyWith(
      color: Theme.of(context).colorScheme.primary,
      fontWeight: FontWeight.bold,
      decoration: TextDecoration.underline,
    );

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: widget.text.substring(cursor, match.start)));
      }

      final recognizer = TapGestureRecognizer()..onTap = () => _openReference(match.reference);
      _recognizers.add(recognizer);

      spans.add(TextSpan(
        text: widget.text.substring(match.start, match.end),
        style: linkStyle,
        recognizer: recognizer,
      ));
      cursor = match.end;
    }
    if (cursor < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: widget.style, children: spans),
      textAlign: widget.textAlign,
    );
  }
}
