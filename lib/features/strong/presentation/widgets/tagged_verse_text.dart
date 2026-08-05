import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/tagged_verse.dart';

/// The verse as a Strong's Bible prints it: the Spanish text with each tagged
/// phrase followed by its number, and every one of them tappable.
///
/// Phrases rather than single words, because that is how the tagging works —
/// one Hebrew word often becomes three Spanish ones, and underlining only
/// part of "y la tierra" would suggest a split that isn't there.
class TaggedVerseText extends StatefulWidget {
  const TaggedVerseText({
    required this.verse,
    required this.fontSize,
    required this.onTapWord,
    super.key,
  });

  final TaggedVerse verse;
  final double fontSize;
  final ValueChanged<String> onTapWord;

  @override
  State<TaggedVerseText> createState() => _TaggedVerseTextState();
}

class _TaggedVerseTextState extends State<TaggedVerseText> {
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

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();

    final colorScheme = Theme.of(context).colorScheme;
    final fontSize = widget.fontSize;

    final plainStyle = TextStyle(
      fontSize: fontSize,
      height: 1.95,
      fontFamilyFallback: AppTheme.scriptureFontFallback,
      color: colorScheme.onSurface,
    );
    final taggedStyle = plainStyle.copyWith(
      decoration: TextDecoration.underline,
      decorationColor: colorScheme.primary.withValues(alpha: 0.45),
    );
    // Small and muted: the numbers have to be readable without competing
    // with the verse they annotate.
    final codeStyle = TextStyle(
      fontSize: fontSize * 0.62,
      fontWeight: FontWeight.w700,
      height: 1.95,
      color: colorScheme.primary,
    );

    final spans = <InlineSpan>[];

    for (final word in widget.verse.words) {
      final code = word.code;
      if (code == null) {
        spans.add(TextSpan(text: word.text, style: plainStyle));
        continue;
      }

      final recognizer = TapGestureRecognizer()..onTap = () => widget.onTapWord(code);
      _recognizers.add(recognizer);

      spans.add(TextSpan(text: word.text, style: taggedStyle, recognizer: recognizer));
      spans.add(TextSpan(text: ' $code', style: codeStyle, recognizer: recognizer));
    }

    return Text.rich(TextSpan(children: spans));
  }
}
