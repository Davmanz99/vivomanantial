import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../bible/domain/bible_reader_route.dart';
import '../../../bible/domain/bible_reference_parser.dart';
import '../../domain/strong_code.dart';

/// Strong's own definitions are full of cross-references — "plural de H433",
/// "de una forma de G3786" — and the occasional scripture citation. The build
/// script leaves the first kind marked `[[H433]]` and spells the second kind
/// out in full; this renders both as links.
final RegExp _crossReference = RegExp(r'\[\[([GH]\d+)\]\]');

/// A dictionary definition, with its cross-references and scripture
/// citations turned into taps.
///
/// Its own widget rather than a variant of [BibleReferenceText] because a
/// definition carries two kinds of link at once, and the Strong's one has to
/// be pulled out of the text before the citation scanner ever sees it.
class StrongDefinitionText extends StatefulWidget {
  const StrongDefinitionText(this.text, {this.style, super.key});

  final String text;
  final TextStyle? style;

  @override
  State<StrongDefinitionText> createState() => _StrongDefinitionTextState();
}

class _StrongDefinitionTextState extends State<StrongDefinitionText> {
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

  TapGestureRecognizer _recognizer(VoidCallback onTap) {
    final recognizer = TapGestureRecognizer()..onTap = onTap;
    _recognizers.add(recognizer);
    return recognizer;
  }

  /// The stretches between cross-references, where a scripture citation may
  /// still be waiting.
  List<InlineSpan> _plainSpans(String text, TextStyle linkStyle) {
    final matches = findBibleReferences(text);
    if (matches.isEmpty) return [TextSpan(text: text)];

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }

      final reference = match.reference;
      spans.add(TextSpan(
        text: text.substring(match.start, match.end),
        style: linkStyle,
        recognizer: _recognizer(() => context.push(bibleReaderRoute(
              book: reference.book,
              chapter: reference.chapter,
              verse: reference.verse,
            ))),
      ));
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();

    final colorScheme = Theme.of(context).colorScheme;
    final baseStyle = widget.style ?? const TextStyle();
    final linkStyle = baseStyle.copyWith(
      color: colorScheme.primary,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: colorScheme.primary.withValues(alpha: 0.4),
    );

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in _crossReference.allMatches(widget.text)) {
      if (match.start > cursor) {
        spans.addAll(_plainSpans(widget.text.substring(cursor, match.start), linkStyle));
      }

      final code = match.group(1)!;
      spans.add(TextSpan(
        text: code,
        style: linkStyle,
        recognizer: _recognizer(() => context.push(strongEntryRoute(code))),
      ));
      cursor = match.end;
    }

    if (cursor < widget.text.length) {
      spans.addAll(_plainSpans(widget.text.substring(cursor), linkStyle));
    }

    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }
}
