import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../strong/presentation/providers/strong_providers.dart';
import '../../../strong/presentation/widgets/strong_definition_text.dart';
import '../../../strong/presentation/widgets/strong_rows.dart';
import '../../../strong/presentation/widgets/strong_source_note.dart';
import '../../../strong/presentation/widgets/tagged_verse_text.dart';
import '../providers/study_providers.dart';
import 'references_tool.dart';

/// The Hebrew or Greek behind the selected verse, each word's definition
/// opening in place.
class OriginalTool extends ConsumerStatefulWidget {
  const OriginalTool({super.key});

  @override
  ConsumerState<OriginalTool> createState() => _OriginalToolState();
}

class _OriginalToolState extends ConsumerState<OriginalTool> {
  final _scroll = ScrollController();
  String? _code;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The definition sits above the list of words, so a word picked far down
  /// the list has to bring it back into view.
  void _define(String? code) {
    setState(() => _code = code);
    if (_scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = ref.watch(studyPlaceProvider);
    ref.listen(studyPlaceProvider, (_, __) => setState(() => _code = null));
    final verse = place.verse;
    if (verse == null) {
      return const PickVerse('Toca un versículo para ver sus palabras en hebreo o griego.');
    }

    final code = _code;
    return AsyncValueView(
      value: ref.watch(
        strongVerseProvider((book: place.book, chapter: place.chapter, verse: verse)),
      ),
      data: (context, tagged) => tagged == null
          ? Center(child: Text('Sin palabras etiquetadas para ${place.label}.'))
          : ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                SectionHeading(title: place.label),
                const SizedBox(height: 8),
                TaggedVerseText(
                  verse: tagged,
                  fontSize: ref.watch(readerFontSizeProvider),
                  onTapWord: _define,
                ),
                const SizedBox(height: 14),
                if (code == null)
                  const Text('Toca una palabra subrayada para ver su definición.')
                else
                  _Definition(code: code),
                const SizedBox(height: 22),
                const SectionHeading(title: 'Palabra por palabra'),
                const SizedBox(height: 10),
                for (final word in tagged.taggedWords) ...[
                  StrongWordRow(word: word, onTap: () => _define(word.code)),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 10),
                const StrongSourceNote(),
              ],
            ),
    );
  }
}

class _Definition extends ConsumerWidget {
  const _Definition({required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AsyncValueView(
          value: ref.watch(strongEntryProvider(code)),
          data: (context, entry) => entry == null
              ? Text('El diccionario no define $code.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.lemma, style: const TextStyle(fontSize: 28, height: 1.3)),
                    Text(
                      '${entry.transliteration} · ${entry.code} · ${entry.languageLabel}',
                      style: TextStyle(fontWeight: FontWeight.w700, color: colors.primary),
                    ),
                    if (entry.definition case final definition?) ...[
                      const SizedBox(height: 10),
                      StrongDefinitionText(definition, style: const TextStyle(height: 1.55)),
                    ],
                    if (entry.renderings case final renderings?) ...[
                      const SizedBox(height: 10),
                      Text('En la Reina-Valera: $renderings', style: const TextStyle(height: 1.5)),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
