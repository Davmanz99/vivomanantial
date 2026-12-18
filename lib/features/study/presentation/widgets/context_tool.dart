import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/text_normalizer.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../domain/study_resources.dart';
import '../../domain/study_text.dart';
import '../providers/study_providers.dart';
import 'note_card.dart';
import 'study_sources.dart';
import 'study_text_view.dart';

/// The setting of the open chapter: what its passage is about, the people,
/// places and customs in it, and when and why its book was written.
class ContextTool extends ConsumerWidget {
  const ContextTool({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(studyPlaceProvider);
    final notes = ref.watch(bookNotesProvider(place.bookNumber));
    final articles = ref
        .watch(chapterArticlesProvider((book: place.bookNumber, chapter: place.chapter)))
        .valueOrNull;

    return AsyncValueView(
      value: ref.watch(bookIntroProvider(place.bookNumber)),
      data: (context, intro) => ListView(
        key: ValueKey('contexto-${place.chapterLabel}'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          SectionHeading(title: 'El pasaje de ${place.chapterLabel}'),
          const SizedBox(height: 10),
          for (final note in notes.valueOrNull?.passagesOf(place.chapter) ?? const <StudyNote>[])
            NoteCard(note: note),
          if (articles != null && articles.isNotEmpty) ...[
            const SizedBox(height: 14),
            const SectionHeading(title: 'Personas, lugares y costumbres'),
            const SizedBox(height: 10),
            _ArticleChips(key: ValueKey(place.chapterLabel), articles: articles),
          ],
          const SizedBox(height: 22),
          SectionHeading(title: 'Trasfondo de ${place.book}'),
          const SizedBox(height: 6),
          _Introduction(key: ValueKey(place.book), intro: intro),
          const StudySourceNote(
            'Aquifer Open Study Notes (Tyndale) y Biblica. Traducción publicada sin revisión '
            'editorial',
          ),
        ],
      ),
    );
  }
}

class _ArticleChips extends ConsumerStatefulWidget {
  const _ArticleChips({required this.articles, super.key});

  final List<DictionaryEntry> articles;

  @override
  ConsumerState<_ArticleChips> createState() => _ArticleChipsState();
}

class _ArticleChipsState extends ConsumerState<_ArticleChips> {
  static const _shown = 12;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final articles = widget.articles;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final article in _all ? articles : articles.take(_shown))
          ActionChip(
            label: Text(article.title),
            onPressed: () => openArticle(ref, article.id),
          ),
        if (!_all && articles.length > _shown)
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: Text('${articles.length - _shown} más'),
            onPressed: () => setState(() => _all = true),
          ),
      ],
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction({required this.intro, super.key});

  final BookIntro intro;

  @override
  Widget build(BuildContext context) {
    Widget tile(String title, List<StudyBlock> blocks, {bool open = false}) => ExpansionTile(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          initiallyExpanded: open,
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          shape: const Border(),
          children: [StudyTextView(blocks: blocks)],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final section in sectionsOf(parseStudyText(intro.tyndale)))
          if (section.title.isEmpty)
            StudyTextView(blocks: section.blocks)
          else
            tile(
              section.title,
              section.blocks,
              open: foldForSearch(section.title).startsWith('contexto'),
            ),
        tile('En pocas palabras (Biblica)', parseStudyText(intro.biblica)),
      ],
    );
  }
}
