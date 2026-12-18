import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/text_normalizer.dart';
import '../../../bible/domain/bible_books.dart';
import '../../../bible/domain/verse_search.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../bible/presentation/providers/bible_search_providers.dart';
import '../../../service/domain/passage_reference.dart';
import '../../domain/deck_builders.dart';
import '../../domain/presenter_models.dart';
import '../providers/presenter_controller.dart';

enum _Step { book, chapter, verse }

/// The Bible in the console's library: one box that takes a citation or the
/// words of a verse, and under it a book → chapter → verse picker for when
/// it is quicker to point than to type.
///
/// Choosing a chapter opens it whole in the centre, so the reading can always
/// go on to its last verse; the verse grid only says where to start.
class BibleLibraryTab extends ConsumerStatefulWidget {
  const BibleLibraryTab({super.key});

  @override
  ConsumerState<BibleLibraryTab> createState() => _BibleLibraryTabState();
}

class _BibleLibraryTabState extends ConsumerState<BibleLibraryTab> with AutomaticKeepAliveClientMixin {
  static const _maxRecent = 8;
  static const _maxResults = 60;

  final _query = TextEditingController();
  final _recent = <PresenterDeck>[];
  Timer? _debounce;

  /// What the word search runs on: the text box once the typing pauses.
  String _words = '';
  String? _error;
  bool _busy = false;

  _Step _step = _Step.book;
  Testament _testament = Testament.old;
  String? _book;
  int? _chapter;

  /// The chapter the verse grid is for.
  PresenterDeck? _deck;

  /// Grows with every passage asked for, so a slow read never replaces the
  /// one picked after it.
  int _request = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  // ---- Opening passages ----------------------------------------------

  /// Reads a passage and opens it in the centre, with [verse] cued when one
  /// was asked for. Returns whether it was found.
  Future<bool> _open(PassageReference reference, {int? verse}) async {
    final request = ++_request;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final verses = await ref.read(bibleRepositoryProvider).getVerses(reference.book, chapter: reference.chapter);
      if (!mounted || request != _request) return false;
      final selected = verses.where((verse) => reference.includes(verse.number)).toList();
      if (selected.isEmpty) {
        setState(() => _error = _notFound(reference, verses.length));
        return false;
      }

      final deck = passageDeck(reference.label, selected);
      setState(() {
        _recent
          ..removeWhere((other) => other.id == deck.id)
          ..insert(0, deck);
        if (_recent.length > _maxRecent) _recent.removeLast();

        // The picker follows along: after "Juan 3:16", chapter 3 of Juan is
        // one click away.
        _book = reference.book;
        _testament = testamentOf(reference.book);
        _chapter = reference.chapter;
        _deck = reference.firstVerse == null ? deck : passageDeck('${reference.book} ${reference.chapter}', verses);
        _step = _Step.verse;
      });

      final controller = ref.read(presenterProvider.notifier);
      controller.open(deck);
      if (verse != null) {
        final index = selected.indexWhere((other) => other.number == verse);
        // Past the title slide.
        if (index >= 0) controller.cue(deck, index + 1);
      }
      return true;
    } catch (error) {
      if (mounted && request == _request) setState(() => _error = 'No se pudo leer el pasaje: $error');
      return false;
    } finally {
      if (mounted && request == _request) setState(() => _busy = false);
    }
  }

  static String _notFound(PassageReference reference, int verses) {
    final chapters = chapterCountOf(reference.book);
    if (reference.chapter > chapters) {
      return '${reference.book} tiene $chapters ${chapters == 1 ? 'capítulo' : 'capítulos'}.';
    }
    return '${reference.book} ${reference.chapter} tiene $verses versículos.';
  }

  void _openChapter(String book, int chapter) => _open(PassageReference(book: book, chapter: chapter));

  void _pickBook(String book) {
    _clearQuery();
    setState(() {
      _book = book;
      _testament = testamentOf(book);
      _chapter = null;
      _deck = null;
      _error = null;
      _step = _Step.chapter;
    });
    // Nothing to choose in Judas or Filemón.
    if (chapterCountOf(book) == 1) _openChapter(book, 1);
  }

  // ---- The search box -------------------------------------------------

  void _onQuery(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _words = text.trim());
    });
    setState(() => _error = null);
  }

  void _clearQuery() {
    _debounce?.cancel();
    _query.clear();
    _words = '';
  }

  Future<void> _submit() async {
    final text = _query.text.trim();
    if (text.isEmpty) return;

    final reference = parsePassageReference(text);
    if (reference != null) {
      if (await _open(reference) && mounted) setState(_clearQuery);
      return;
    }
    final books = _booksLike(text);
    if (books.length == 1) {
      _pickBook(books.single);
      return;
    }
    // Enter does not wait for the pause in the typing.
    _debounce?.cancel();
    setState(() => _words = text);
  }

  /// Books whose name starts with what was typed, with or without its number:
  /// "sam" offers 1 and 2 Samuel.
  static List<String> _booksLike(String text) {
    final needle = foldForSearch(text.trim());
    if (needle.isEmpty) return const [];
    return [
      for (final book in bibleBooks)
        if (foldForSearch(book).startsWith(needle) ||
            foldForSearch(book).replaceFirst(RegExp(r'^\d '), '').startsWith(needle))
          book,
    ];
  }

  // ---- Layout ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final searching = _query.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
          child: TextField(
            controller: _query,
            decoration: InputDecoration(
              hintText: 'Cita o palabras',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              suffixIcon: _busy
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : searching
                      ? IconButton(
                          tooltip: 'Borrar',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() {
                            _clearQuery();
                            _error = null;
                          }),
                        )
                      : null,
            ),
            onChanged: _onQuery,
            onSubmitted: (_) => _submit(),
          ),
        ),
        if (!searching)
          _Path(
            book: _book,
            chapter: _chapter,
            step: _step,
            onBook: () => setState(() => _step = _Step.book),
            onChapter: _book == null ? null : () => setState(() => _step = _Step.chapter),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        Expanded(
          child: searching
              ? _buildResults(context)
              : switch (_step) {
                  _Step.book => _buildBooks(context),
                  _Step.chapter => _buildChapters(context),
                  _Step.verse => _buildVerses(context),
                },
        ),
      ],
    );
  }

  Widget _buildResults(BuildContext context) {
    final text = _query.text.trim();
    final reference = parsePassageReference(text);
    final books = reference == null ? _booksLike(text) : const <String>[];
    // A citation is an answer already; one or two letters match everything.
    final byWords = reference == null && _words.length >= 3;
    final index = byWords ? ref.watch(verseSearchIndexProvider) : null;
    final found = index?.valueOrNull?.search(VerseQuery.parse(_words), limit: _maxResults);
    final matches = found?.matches ?? const <VerseMatch>[];

    final rows = <Widget>[
      if (reference != null)
        _Row(
          icon: Icons.menu_book_rounded,
          title: 'Abrir ${reference.label}',
          subtitle: 'Enter',
          onTap: _submit,
        ),
      for (final book in books.take(6))
        _Row(
          icon: Icons.auto_stories_rounded,
          title: book,
          subtitle: chapterCountOf(book) == 1 ? '1 capítulo' : '${chapterCountOf(book)} capítulos',
          onTap: () => _pickBook(book),
        ),
      if (index != null && index.isLoading) const _Hint('Preparando la búsqueda…', busy: true),
      if (index != null && index.hasError) _Hint('No se pudo buscar: ${index.error}'),
      if (found != null && found.isEmpty && books.isEmpty) const _Hint('Ningún versículo tiene esas palabras.'),
      if (found != null && !found.isEmpty)
        _Hint(found.isCapped
            ? '${found.total} versículos. Añade otra palabra para acercarte.'
            : found.total == 1
                ? '1 versículo'
                : '${found.total} versículos'),
      if (reference == null && !byWords && books.isEmpty) const _Hint('Escribe una cita (Juan 3:16) o unas palabras.'),
    ];

    return ListView.builder(
      key: const PageStorageKey('bible-results'),
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
      itemCount: rows.length + matches.length,
      itemBuilder: (context, position) {
        if (position < rows.length) return rows[position];
        final match = matches[position - rows.length];
        return _MatchRow(
          match: match,
          // The whole chapter, waiting at the verse: the reading usually goes
          // on from it. The results stay, to try the next one.
          onTap: () => _open(
            PassageReference(book: match.verse.book, chapter: match.verse.chapter),
            verse: match.verse.number,
          ),
        );
      },
    );
  }

  Widget _buildBooks(BuildContext context) {
    final books = _testament == Testament.old ? oldTestamentBooks : newTestamentBooks;
    return CustomScrollView(
      key: ValueKey(_testament),
      slivers: [
        if (_recent.isNotEmpty)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  for (final deck in _recent)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.history_rounded, size: 16),
                        label: Text(deck.title),
                        onPressed: () => ref.read(presenterProvider.notifier).open(deck),
                      ),
                    ),
                ],
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 16, 8),
            child: SegmentedButton<Testament>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                for (final testament in Testament.values)
                  ButtonSegment(value: testament, label: Text(testament.shortLabel)),
              ],
              selected: {_testament},
              onSelectionChanged: (selection) => setState(() => _testament = selection.first),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(10, 0, 16, 12),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: 36,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: books.length,
            itemBuilder: (context, index) => _Cell(
              label: books[index],
              selected: books[index] == _book,
              alignment: Alignment.centerLeft,
              onTap: () => _pickBook(books[index]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChapters(BuildContext context) {
    final book = _book!;
    return GridView.builder(
      key: ValueKey(book),
      padding: const EdgeInsets.fromLTRB(10, 6, 16, 12),
      gridDelegate: _numbers,
      itemCount: chapterCountOf(book),
      itemBuilder: (context, index) => _Cell(
        label: '${index + 1}',
        selected: index + 1 == _chapter,
        onTap: () => _openChapter(book, index + 1),
      ),
    );
  }

  Widget _buildVerses(BuildContext context) {
    final deck = _deck;
    final book = _book, chapter = _chapter;
    if (deck == null || book == null || chapter == null) return const SizedBox.shrink();

    final state = ref.watch(presenterProvider);
    final controller = ref.read(presenterProvider.notifier);

    return CustomScrollView(
      key: ValueKey(deck.id),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 10, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Capítulo anterior',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: chapter > 1 ? () => _openChapter(book, chapter - 1) : null,
                ),
                Expanded(
                  child: Text(
                    'Versículos',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Capítulo siguiente',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: chapter < chapterCountOf(book) ? () => _openChapter(book, chapter + 1) : null,
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(10, 0, 16, 12),
          sliver: SliverGrid.builder(
            gridDelegate: _numbers,
            // The first slide is the title.
            itemCount: deck.slides.length - 1,
            itemBuilder: (context, position) {
              final index = position + 1;
              final live = state.mode == OutputMode.live && state.liveDeck?.id == deck.id && state.liveIndex == index;
              final cued = state.previewDeck?.id == deck.id && state.previewIndex == index;
              return _Cell(
                label: '$index',
                selected: cued,
                live: live,
                // A second click puts up the verse already waiting, as in the
                // slides of the centre.
                onTap: () => cued ? controller.show(deck, index) : _cueOrShow(controller, deck, index),
              );
            },
          ),
        ),
      ],
    );
  }

  void _cueOrShow(PresenterController controller, PresenterDeck deck, int index) {
    // After a citation ("Juan 3:16") the grid is of the whole chapter while
    // the centre holds one verse: bring the chapter there too.
    if (ref.read(presenterProvider).openDeck?.id != deck.id) controller.open(deck);
    controller.select(deck, index);
  }

  static const _numbers = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 48,
    mainAxisExtent: 38,
    mainAxisSpacing: 6,
    crossAxisSpacing: 6,
  );
}

/// "Salmos ▾  Cap. 62 ▾": where the picker is, and the way back to either
/// step.
class _Path extends StatelessWidget {
  const _Path({
    required this.book,
    required this.chapter,
    required this.step,
    required this.onBook,
    required this.onChapter,
  });

  final String? book;
  final int? chapter;
  final _Step step;
  final VoidCallback onBook;
  final VoidCallback? onChapter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: _PathButton(label: book ?? 'Libro', active: step == _Step.book, onPressed: onBook),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: _PathButton(
              label: chapter == null ? 'Capítulo' : 'Cap. $chapter',
              active: step == _Step.chapter,
              onPressed: onChapter,
            ),
          ),
        ],
      ),
    );
  }
}

class _PathButton extends StatelessWidget {
  const _PathButton({required this.label, required this.active, required this.onPressed});

  final String label;
  final bool active;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.only(left: 12, right: 4),
        side: BorderSide(color: active ? colorScheme.primary : colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
      ),
      onPressed: onPressed,
      child: Row(
        children: [
          Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.arrow_drop_down_rounded),
        ],
      ),
    );
  }
}

/// A book, a chapter or a verse to click.
class _Cell extends StatelessWidget {
  const _Cell({
    required this.label,
    required this.selected,
    required this.onTap,
    this.live = false,
    this.alignment = Alignment.center,
  });

  final String label;
  final bool selected;

  /// On the screens right now: red, as everywhere in the console.
  final bool live;
  final Alignment alignment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final background = live
        ? const Color(0xFFEF4444)
        : selected
            ? colorScheme.primary
            : Colors.white.withValues(alpha: 0.06);
    final foreground = live
        ? Colors.white
        : selected
            ? colorScheme.onPrimary
            : colorScheme.onSurface;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          alignment: alignment,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: foreground),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
        leading: Icon(icon, size: 20),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle),
        onTap: onTap,
      ),
    );
  }
}

/// A verse found by its words, with the words marked.
class _MatchRow extends StatelessWidget {
  const _MatchRow({required this.match, required this.onTap});

  final VerseMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Same length once replaced, so the highlights still fall in place.
    final text = match.verse.text.replaceAll('\n', ' ');
    final marked = TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w700);
    final spans = <TextSpan>[];
    var from = 0;
    for (final (start, end) in match.highlights) {
      // An "a" or a "y" is in half the words of any verse: marking every one
      // would hide the words that were looked for.
      if (end - start < 2) continue;
      spans
        ..add(TextSpan(text: text.substring(from, start)))
        ..add(TextSpan(text: text.substring(start, end), style: marked));
      from = end;
    }
    spans.add(TextSpan(text: text.substring(from)));

    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
        title: Text(match.verse.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text.rich(TextSpan(children: spans), maxLines: 3, overflow: TextOverflow.ellipsis),
        onTap: onTap,
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text, {this.busy = false});

  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Row(
        children: [
          if (busy) ...[
            const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
          ],
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}
