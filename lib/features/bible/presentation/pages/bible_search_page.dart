import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/empty_search_results.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../domain/bible_books.dart';
import '../../domain/bible_reader_route.dart';
import '../../domain/bible_reference_parser.dart';
import '../../domain/verse_search.dart';
import '../providers/bible_search_providers.dart';
import '../../../../shared/widgets/scroll_away_header.dart';

/// Below this the query is too broad to answer anything: two letters match
/// tens of thousands of verses, and the list would be a wall rather than a
/// result.
const _minQueryLength = 3;

/// How many verses a query shows. "Dios" alone matches nearly four thousand;
/// what helps past the first couple of hundred is another word, not more
/// scrolling.
const _resultLimit = 200;

/// Finding a verse by what you remember of it, rather than by where it is.
///
/// The book picker already answers "take me to Juan 3" — this answers the
/// question people actually arrive with, "¿dónde dice aquello de...?", which
/// until now had no way in at all: the reader could only be navigated, never
/// searched.
class BibleSearchPage extends ConsumerStatefulWidget {
  const BibleSearchPage({this.initialQuery = '', super.key});

  static const route = '/bible/buscar';

  /// Opens the search already carrying [query] — used by the book picker,
  /// which hands over the words that matched no book title.
  static String routeFor(String query) {
    final trimmed = query.trim();
    return trimmed.isEmpty ? route : '$route?q=${Uri.encodeQueryComponent(trimmed)}';
  }

  final String initialQuery;

  @override
  ConsumerState<BibleSearchPage> createState() => _BibleSearchPageState();
}

class _BibleSearchPageState extends ConsumerState<BibleSearchPage> {
  late final TextEditingController _searchController =
      TextEditingController(text: widget.initialQuery);

  late String _query = widget.initialQuery;

  SearchScope _scope = SearchScope.all;
  SearchSort _sort = SearchSort.relevance;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _setQuery(String query) => setState(() => _query = query);

  void _useExample(String example) {
    _searchController.text = example;
    _searchController.selection = TextSelection.collapsed(offset: example.length);
    _setQuery(example);
  }

  void _openVerse(BibleVerseTarget target) {
    context.push(bibleReaderRoute(
      book: target.book,
      chapter: target.chapter,
      verse: target.verse,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(verseSearchIndexProvider);
    final query = _query.trim();
    final isSearchable = query.length >= _minQueryLength;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/bible'),
        title: const Text('Vivo Manantial'),
      ),
      body: ScrollAwayHeader(
        header: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(
                title: 'Buscar en la Biblia',
                subtitle: 'Escribe las palabras que recuerdas del versículo',
              ),
              const SizedBox(height: 20),
              SearchField(
                controller: _searchController,
                hintText: 'Ej: de tal manera amó Dios',
                onChanged: _setQuery,
              ),
              const SizedBox(height: 12),
              _ScopeSelector(
                scope: _scope,
                onChanged: (scope) => setState(() => _scope = scope),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
        body: !isSearchable
            ? _SearchIntro(onExample: _useExample)
            : index.when(
                loading: () => const _PreparingIndex(),
                error: (error, _) => _IndexError(
                  error: error,
                  onRetry: () => ref.invalidate(verseSearchIndexProvider),
                ),
                data: (index) => _buildResults(index, query),
              ),
      ),
    );
  }

  Widget _buildResults(VerseSearchIndex index, String query) {
    final results = index.search(
      VerseQuery.parse(query),
      scope: _scope,
      sort: _sort,
      limit: _resultLimit,
    );

    // A typed citation is answered as a citation. Someone who writes
    // "juan 3:16" knows where they are going, and making them read a results
    // list to get there would be a step backwards from the book picker.
    final reference = _referenceIn(query);

    if (results.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (reference != null) ...[
            _ReferenceShortcut(target: reference, onOpen: _openVerse),
            const SizedBox(height: 18),
          ],
          EmptySearchResults(query: query),
          const SizedBox(height: 12),
          Text(
            'Prueba con menos palabras, o con otras del mismo versículo. '
            'Los acentos y las mayúsculas no importan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    final leading = reference == null ? 1 : 2;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: results.matches.length + leading + 1,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, position) {
        if (reference != null && position == 0) {
          return _ReferenceShortcut(target: reference, onOpen: _openVerse);
        }

        if (position == leading - 1) {
          return _ResultsSummary(
            results: results,
            sort: _sort,
            onSortChanged: (sort) => setState(() => _sort = sort),
          );
        }

        if (position == results.matches.length + leading) {
          return _ResultsFooter(results: results);
        }

        return _MatchRow(
          match: results.matches[position - leading],
          onOpen: _openVerse,
        );
      },
    );
  }
}

/// Where a result sends the reader — the verse itself, not just its chapter.
typedef BibleVerseTarget = ({String book, int chapter, int verse});

/// Reads [query] as a citation, tolerating the lower case people type: the
/// reference parser wants "Juan 3:16", and nobody reaches for the shift key
/// in a search box.
BibleVerseTarget? _referenceIn(String query) {
  final capitalized = query
      .split(' ')
      .map((word) => word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');

  final reference = parseVerseCitation(capitalized);
  if (reference == null) return null;

  // A citation past the end of its book is a typo, not a destination.
  if (reference.chapter > chapterCountOf(reference.book)) return null;

  return reference;
}

/// Which half of the Bible to look in.
class _ScopeSelector extends StatelessWidget {
  const _ScopeSelector({required this.scope, required this.onChanged});

  final SearchScope scope;
  final ValueChanged<SearchScope> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final option in SearchScope.values) ...[
            ChoiceChip(
              label: Text(option.label),
              selected: scope == option,
              onSelected: (_) => onChanged(option),
              visualDensity: VisualDensity.compact,
              labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

/// The count, and the order it is in.
class _ResultsSummary extends StatelessWidget {
  const _ResultsSummary({
    required this.results,
    required this.sort,
    required this.onSortChanged,
  });

  final VerseSearchResults results;
  final SearchSort sort;
  final ValueChanged<SearchSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${results.total} ${results.total == 1 ? 'versículo' : 'versículos'}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () => onSortChanged(sort.other),
            icon: const Icon(Icons.swap_vert_rounded, size: 18),
            label: Text(sort.label),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultsFooter extends StatelessWidget {
  const _ResultsFooter({required this.results});

  final VerseSearchResults results;

  @override
  Widget build(BuildContext context) {
    if (!results.isCapped) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        'Se muestran los primeros ${results.matches.length} de ${results.total}. '
        'Añade otra palabra para acotar la búsqueda.',
        style: TextStyle(
          fontSize: 12.5,
          height: 1.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// One verse that matched: its citation, and the text with the words that
/// matched picked out — which is what lets the reader recognise the verse
/// without opening it.
class _MatchRow extends StatelessWidget {
  const _MatchRow({required this.match, required this.onOpen});

  final VerseMatch match;
  final ValueChanged<BibleVerseTarget> onOpen;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final verse = match.verse;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onOpen((book: verse.book, chapter: verse.chapter, verse: verse.number)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      verse.reference,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: colorScheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 6),
              RichText(
                // Not inherited by RichText, unlike Text.
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  children: _highlightedSpans(
                    text: verse.text,
                    highlights: match.highlights,
                    color: colorScheme.onSurface,
                    highlightColor: colorScheme.primary,
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.55,
                    fontFamilyFallback: AppTheme.scriptureFontFallback,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Splits [text] into plain and emphasised runs at [highlights].
///
/// The ranges come from the folded copy of the verse, which is the same
/// length character for character, so they land on the original text without
/// any translation.
List<TextSpan> _highlightedSpans({
  required String text,
  required List<(int start, int end)> highlights,
  required Color color,
  required Color highlightColor,
}) {
  final spans = <TextSpan>[];
  var cursor = 0;

  for (final (start, end) in highlights) {
    if (start >= text.length) break;
    final safeEnd = end > text.length ? text.length : end;
    if (start > cursor) spans.add(TextSpan(text: text.substring(cursor, start)));

    spans.add(TextSpan(
      text: text.substring(start, safeEnd),
      style: TextStyle(fontWeight: FontWeight.w800, color: highlightColor),
    ));
    cursor = safeEnd;
  }

  if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));

  return spans;
}

/// The way straight to a verse when the query was its address.
class _ReferenceShortcut extends StatelessWidget {
  const _ReferenceShortcut({required this.target, required this.onOpen});

  final BibleVerseTarget target;
  final ValueChanged<BibleVerseTarget> onOpen;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final reference = '${target.book} ${target.chapter}:${target.verse}';

    return Material(
      color: colorScheme.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        onTap: () => onOpen(target),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Icon(Icons.my_location_rounded, size: 19, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Ir a $reference',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown while the index is being built. It says what the wait is for and
/// that it is paid once — a bare spinner on a search box reads as a search
/// that is taking too long.
class _PreparingIndex extends StatelessWidget {
  const _PreparingIndex();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ScrollableCenter(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              'Preparando la búsqueda',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Se leen los 66 libros una sola vez. Después los resultados '
              'aparecen mientras escribes.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.5, color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _IndexError extends StatelessWidget {
  const _IndexError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(
              'No se pudo preparar la búsqueda.\n$error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}

/// A few searches worth trying, chosen so each one demonstrates a different
/// rule of the box: several words in any order, an exact phrase in quotes,
/// and a citation typed straight in.
const _examples = [
  'de tal manera amó Dios',
  '"lampara es a mis pies"',
  'todo lo puedo en Cristo',
  'no temas',
  'Juan 3:16',
];

/// What the screen shows before there is anything to search for: how the box
/// behaves, and something to tap for anyone who would rather start by seeing
/// it work.
class _SearchIntro extends StatelessWidget {
  const _SearchIntro({required this.onExample});

  final ValueChanged<String> onExample;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        // The examples come before the rules: tapping one shows what the box
        // does in a second, which is quicker than reading four lines about it.
        Text(
          'PRUEBA CON',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final example in _examples)
              ActionChip(
                label: Text(example),
                onPressed: () => onExample(example),
                visualDensity: VisualDensity.compact,
                labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.panelBackground(colorScheme),
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.manage_search_rounded, size: 20, color: colorScheme.primary),
                  const SizedBox(width: 10),
                  Text(
                    'Si no recuerdas la cita',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _Rule(
                icon: Icons.abc_rounded,
                text: 'Escribe varias palabras sueltas: aparecen los versículos '
                    'que las tienen todas, en cualquier orden.',
              ),
              const _Rule(
                icon: Icons.format_quote_rounded,
                text: 'Entre comillas, "así mismo", busca la frase exacta.',
              ),
              const _Rule(
                icon: Icons.spellcheck_rounded,
                text: 'Los acentos, las mayúsculas y la ñ dan igual: "senor" '
                    'encuentra "Señor".',
              ),
              const _Rule(
                icon: Icons.my_location_rounded,
                text: 'Y si sí recuerdas la cita, escríbela ("Juan 3:16") para '
                    'ir directo.',
                isLast: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.icon, required this.text, this.isLast = false});

  final IconData icon;
  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13.5, height: 1.5, color: colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
