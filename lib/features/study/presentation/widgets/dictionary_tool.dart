import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/text_normalizer.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../domain/study_resources.dart';
import '../providers/study_providers.dart';
import 'study_sources.dart';
import 'study_text_view.dart';

/// The Bible dictionary: the articles on the open chapter, a search over all
/// of them, and the one being read.
class DictionaryTool extends ConsumerStatefulWidget {
  const DictionaryTool({super.key});

  @override
  ConsumerState<DictionaryTool> createState() => _DictionaryToolState();
}

class _DictionaryToolState extends ConsumerState<DictionaryTool> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<DictionaryEntry> _matches(DictionaryIndex index) {
    final query = foldForSearch(_search.text.trim());
    final starts = <DictionaryEntry>[];
    final holds = <DictionaryEntry>[];
    for (final entry in index.entries) {
      final at = foldForSearch(entry.title).indexOf(query);
      if (at == 0) starts.add(entry);
      if (at > 0) holds.add(entry);
    }
    return [...starts, ...holds];
  }

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(openArticleProvider);
    if (open != null) return _ArticleView(id: open);

    final place = ref.watch(studyPlaceProvider);
    final searching = _search.text.trim().isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: SearchField(
            controller: _search,
            hintText: 'Persona, lugar, costumbre…',
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: searching
              ? AsyncValueView(
                  value: ref.watch(dictionaryIndexProvider),
                  data: (context, index) {
                    final found = _matches(index);
                    return _EntryList(
                      title: found.length == 1 ? '1 artículo' : '${found.length} artículos',
                      entries: found,
                    );
                  },
                )
              : AsyncValueView(
                  value: ref.watch(
                    chapterArticlesProvider((book: place.bookNumber, chapter: place.chapter)),
                  ),
                  data: (context, entries) =>
                      _EntryList(title: 'En ${place.chapterLabel}', entries: entries),
                ),
        ),
      ],
    );
  }
}

class _EntryList extends ConsumerWidget {
  const _EntryList({required this.title, required this.entries});

  final String title;
  final List<DictionaryEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(title, style: Theme.of(context).textTheme.labelLarge),
          );
        }
        final entry = entries[index - 1];
        return ListTile(
          dense: true,
          title: Text(entry.title, style: const TextStyle(fontSize: 15)),
          trailing: const Icon(Icons.chevron_right, size: 18),
          onTap: () => openArticle(ref, entry.id),
        );
      },
    );
  }
}

class _ArticleView extends ConsumerWidget {
  const _ArticleView({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: TextButton.icon(
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Todos los artículos'),
            onPressed: () => ref.read(openArticleProvider.notifier).state = null,
          ),
        ),
        Expanded(
          child: AsyncValueView(
            value: ref.watch(articleProvider(id)),
            data: (context, article) => article == null
                ? const Center(child: Text('Este artículo no está en el diccionario.'))
                : SelectionArea(
                    child: ListView(
                      key: ValueKey(id),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        Text(article.title, style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 12),
                        StudyTextView.source(article.text),
                        const StudySourceNote('Aquifer Open Bible Dictionary (Tyndale)'),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
