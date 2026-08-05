import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/text_normalizer.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/empty_search_results.dart';
import '../../../../shared/widgets/icon_tile.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../../strong/presentation/pages/strong_dictionary_page.dart';
import '../../domain/bible_books.dart';
import '../../domain/bible_reader_route.dart';
import '../providers/reading_progress_providers.dart';
import '../widgets/chapter_picker_sheet.dart';
import 'bible_search_page.dart';

/// The book picker, split by testament.
///
/// One flat list of 66 rows meant scrolling past the whole Old Testament to
/// reach the Gospels, which is the most common destination. Tabs put both
/// halves one tap apart, and the search box covers the case where the reader
/// already knows the book and shouldn't have to know which half it is in.
class BookSelectorPage extends StatefulWidget {
  const BookSelectorPage({super.key});

  @override
  State<BookSelectorPage> createState() => _BookSelectorPageState();
}

class _BookSelectorPageState extends State<BookSelectorPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _isSearching => _query.trim().isNotEmpty;

  /// Picking a book asks which chapter before opening the reader, which is
  /// how every Bible app works and what the reader itself expects — it shows
  /// exactly one chapter, never a whole book run together.
  Future<void> _open(String book) async {
    final chapter = await ChapterPickerSheet.show(context, book: book);
    if (chapter == null || !mounted) return;

    context.push(bibleReaderRoute(book: book, chapter: chapter));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: Testament.values.length,
      child: Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(fallbackLocation: '/'),
          title: const Text('Vivo Manantial'),
          actions: [
            IconButton(
              icon: const Icon(Icons.manage_search),
              tooltip: 'Buscar en el texto',
              onPressed: () => context.push(BibleSearchPage.routeFor(_query)),
            ),
            IconButton(
              icon: const Icon(Icons.translate),
              tooltip: 'Diccionario Strong',
              onPressed: () => context.push(StrongDictionaryPage.route),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                children: [
                  const PageHeader(title: 'Biblia', subtitle: '66 libros'),
                  const SizedBox(height: 20),
                  SearchField(
                    controller: _searchController,
                    hintText: 'Buscar libro...',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ],
              ),
            ),
            // While searching, both testaments are shown together — hunting
            // for "Juan" shouldn't depend on guessing the right tab first.
            if (_isSearching)
              Expanded(child: _SearchResults(query: _query, onOpen: _open))
            else ...[
              const TabBar(
                tabs: [
                  Tab(text: 'Antiguo'),
                  Tab(text: 'Nuevo'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _BookList(books: oldTestamentBooks, onOpen: _open),
                    _BookList(books: newTestamentBooks, onOpen: _open),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One testament's books, numbered within that testament — "Mateo 01" reads
/// as the first Gospel, whereas its canonical position (40) means nothing to
/// someone looking for it.
class _BookList extends StatelessWidget {
  const _BookList({required this.books, required this.onOpen});

  final List<String> books;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      itemCount: books.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final book = books[index];
        return _BookRow(
          book: book,
          position: index + 1,
          onOpen: onOpen,
        );
      },
    );
  }
}

/// A book row carrying its own progress — this list *is* the reading plan.
///
/// Per book rather than against the whole Bible on purpose: finishing Mateo
/// reads as 100% of something, where the same chapters counted against 1189
/// barely move and make steady reading feel futile.
class _BookRow extends ConsumerWidget {
  const _BookRow({required this.book, required this.position, required this.onOpen});

  final String book;
  final int position;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(bookSummaryProvider(book));
    final colorScheme = Theme.of(context).colorScheme;

    return ContentRow(
      leading: summary.isComplete
          ? IconTile(icon: Icons.check_rounded, color: colorScheme.primary)
          : NumberTile(label: position.toString().padLeft(2, '0')),
      title: book,
      subtitle: summary.read == 0
          ? '${summary.total} ${summary.total == 1 ? 'capítulo' : 'capítulos'}'
          : '${summary.read} de ${summary.total} · ${formatPercent(summary.fraction)}',
      // Only once there is something to show: an empty bar on all 66 rows
      // would be visual noise that says nothing.
      trailing: summary.read == 0
          ? null
          : SizedBox(
              width: 52,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: summary.fraction,
                  minHeight: 5,
                  backgroundColor: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
            ),
      onTap: () => onOpen(book),
    );
  }
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({required this.query, required this.onOpen});

  final String query;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final matches = bibleBooks.where((book) => matchesQuery(book, query)).toList();

    // Typing here is a guess at what the box does. Words that name no book
    // are almost always words *from* a verse, so the way on is offered right
    // where that guess lands rather than hidden behind the app bar's icon.
    if (matches.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          _FullTextSearchRow(query: query),
          const SizedBox(height: 20),
          EmptySearchResults(query: query),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      itemCount: matches.length + 1,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == matches.length) return _FullTextSearchRow(query: query);

        final book = matches[index];
        final testament = testamentOf(book);
        return ContentRow(
          tag: testament.shortLabel,
          tagColor: testament == Testament.old ? colorScheme.tertiary : colorScheme.secondary,
          title: book,
          onTap: () => onOpen(book),
        );
      },
    );
  }
}

/// Carries the words typed into the book box over to the text search, which
/// is where they belong when they are not the name of a book.
class _FullTextSearchRow extends StatelessWidget {
  const _FullTextSearchRow({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        onTap: () => context.push(BibleSearchPage.routeFor(query)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Icon(Icons.manage_search, size: 20, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Buscar "$query" en el texto de la Biblia',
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
