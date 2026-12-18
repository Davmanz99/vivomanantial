import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/study_text.dart';
import '../providers/study_providers.dart';
import 'passage_dialog.dart';

/// A note or an article, with its citations and cross-links alive: a verse
/// opens in a small window over the desk, so the place being studied is not
/// lost, and a term opens in the dictionary.
class StudyTextView extends ConsumerStatefulWidget {
  const StudyTextView({required this.blocks, super.key});

  StudyTextView.source(String source, {super.key}) : blocks = parseStudyText(source);

  final List<StudyBlock> blocks;

  @override
  ConsumerState<StudyTextView> createState() => _StudyTextViewState();
}

class _StudyTextViewState extends ConsumerState<StudyTextView> {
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

  TapGestureRecognizer _onTap(VoidCallback action) {
    final recognizer = TapGestureRecognizer()..onTap = action;
    _recognizers.add(recognizer);
    return recognizer;
  }

  TextSpan _span(StudySpan span, TextStyle link) => switch (span) {
        PlainSpan(:final text, :final italic, :final bold) => TextSpan(
            text: text,
            style: TextStyle(
              fontStyle: italic ? FontStyle.italic : null,
              fontWeight: bold ? FontWeight.w700 : null,
            ),
          ),
        PassageSpan(:final text, :final start, :final end) => TextSpan(
            text: text,
            style: link,
            recognizer: _onTap(() => PassageDialog.show(context, start: start, end: end)),
          ),
        ArticleSpan(:final text, :final articleId) => TextSpan(
            text: text,
            style: link,
            recognizer: _onTap(() => openArticle(ref, articleId)),
          ),
      };

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();

    final colors = Theme.of(context).colorScheme;
    // A step under the scripture, at whatever size the reader chose for it.
    final size = ref.watch(readerFontSizeProvider) - 2;
    final body = TextStyle(fontSize: size, height: 1.55, color: colors.onSurface);
    final link = TextStyle(color: colors.primary, fontWeight: FontWeight.w600);

    Widget line(StudyBlock block) {
      final text = Text.rich(
        TextSpan(children: [for (final span in block.spans) _span(span, link)]),
        style: block.kind == StudyBlockKind.heading
            ? body.copyWith(fontSize: size + 1, fontWeight: FontWeight.w800, height: 1.3)
            : body,
      );
      return switch (block.kind) {
        StudyBlockKind.heading => Padding(padding: const EdgeInsets.only(top: 8), child: text),
        StudyBlockKind.paragraph => text,
        StudyBlockKind.item => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('•  ', style: body.copyWith(color: colors.primary)),
              Expanded(child: text),
            ],
          ),
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in widget.blocks)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: line(block)),
      ],
    );
  }
}

/// Opens an article in the dictionary, wherever on the desk it was asked for.
void openArticle(WidgetRef ref, String id) {
  ref.read(openArticleProvider.notifier).state = id;
  ref.read(studyToolProvider.notifier).state = StudyTool.dictionary;
  ref.read(studyTextVisibleProvider.notifier).state = false;
}
