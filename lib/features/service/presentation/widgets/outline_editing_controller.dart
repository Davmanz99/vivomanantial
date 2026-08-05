import 'package:flutter/material.dart';

import '../../domain/passage_reference.dart';

/// The text controller behind the outline field, which paints every citation
/// it recognises as you type.
///
/// This is the whole feedback loop of the screen. A reference that lights up
/// has been understood and will carry its verse to the printed sheet and to
/// the pulpit; one that stays plain has not, and the person writing finds
/// that out while their hands are still on the keyboard — not on Sunday.
class OutlineEditingController extends TextEditingController {
  OutlineEditingController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // While an IME is mid-word the composing underline matters more than the
    // highlight, and the text is half-typed anyway.
    if (withComposing && value.isComposingRangeValid) {
      return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    }

    final matches = findPassageReferences(text);
    if (matches.isEmpty) return TextSpan(text: text, style: style);

    final highlight = (style ?? const TextStyle()).copyWith(
      color: Theme.of(context).colorScheme.primary,
      fontWeight: FontWeight.w700,
    );

    final spans = <TextSpan>[];
    var cursor = 0;
    for (final match in matches) {
      // Overlapping matches cannot happen, but a defensive skip keeps a
      // future change to the pattern from throwing inside a build.
      if (match.start < cursor) continue;
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start), style: style));
      }
      spans.add(TextSpan(text: text.substring(match.start, match.end), style: highlight));
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: style));
    }

    return TextSpan(style: style, children: spans);
  }
}
