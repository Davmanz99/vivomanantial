import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/scroll_away_header.dart';
import '../../domain/bible_books.dart';
import '../providers/bible_providers.dart';
import '../providers/reading_progress_providers.dart';

/// Where the chapter picker sends the reader: a chapter, and the passage in
/// it when one was picked — [verse] to [toVerse], both included. `null`
/// opens at the top of the chapter.
typedef BiblePlace = ({int chapter, int? verse, int? toVerse});

/// The chapter grid, followed by the verse grid.
///
/// Book → chapter → verse is how every Bible app finds a passage; stopping
/// at the chapter left a reader who can barely see scrolling through dozens
/// of verses to find the one they wanted.
///
/// Replaces a dialog that asked the reader to type a chapter number: that
/// required knowing how many chapters the book has, offered no way to browse,
/// and silently accepted numbers that don't exist. A grid shows the whole
/// book at a glance and doubles as the progress view — read chapters are
/// filled in, so you can see how far you've got without leaving the reader.
class ChapterPickerSheet extends ConsumerStatefulWidget {
  const ChapterPickerSheet({
    required this.book,
    required this.currentChapter,
    super.key,
  });

  final String book;
  final int? currentChapter;

  /// Returns the chosen chapter and verse, or `null` if the sheet was
  /// dismissed.
  static Future<BiblePlace?> show(
    BuildContext context, {
    required String book,
    int? currentChapter,
  }) {
    return showModalBottomSheet<BiblePlace>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => ChapterPickerSheet(book: book, currentChapter: currentChapter),
    );
  }

  @override
  ConsumerState<ChapterPickerSheet> createState() => _ChapterPickerSheetState();
}

class _ChapterPickerSheetState extends ConsumerState<ChapterPickerSheet> {
  /// Set once a chapter has been tapped: the sheet then asks for the verse.
  int? _chapter;

  @override
  Widget build(BuildContext context) {
    final chapter = _chapter;
    if (chapter != null) {
      return _VerseStep(
        book: widget.book,
        chapter: chapter,
        onBack: () => setState(() => _chapter = null),
      );
    }
    return _buildChapters(context);
  }

  Widget _buildChapters(BuildContext context) {
    final book = widget.book;
    final currentChapter = widget.currentChapter;
    final colorScheme = Theme.of(context).colorScheme;
    final chapterCount = chapterCountOf(book);
    final readChapters = ref.watch(readChaptersProvider);
    final readCount = ref.watch(bookProgressProvider(book));

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  readCount == chapterCount
                      ? 'Libro completo · $chapterCount capítulos'
                      : '$readCount de $chapterCount leídos · '
                          'te ${chapterCount - readCount == 1 ? 'queda' : 'quedan'} '
                          '${chapterCount - readCount}',
                  style: TextStyle(
                    fontSize: 13,
                    color: readCount == chapterCount
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (readCount > 0)
            TextButton(
              onPressed: () => ref.read(readChaptersProvider.notifier).clearBook(book),
              child: const Text('Reiniciar'),
            ),
        ],
      ),
    );

    // Cells grow with the text, so a three-digit chapter still fits in one
    // at the enlarged app sizes.
    final cellExtent = max(64.0, MediaQuery.textScalerOf(context).scale(15) * 2.6);
    final grid = SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: cellExtent,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1,
        ),
        itemCount: chapterCount,
        itemBuilder: (context, index) {
          final chapter = index + 1;
          return _ChapterCell(
            chapter: chapter,
            isCurrent: chapter == currentChapter,
            isRead: readChapters.contains(readChapterKey(book, chapter)),
            onTap: () => setState(() => _chapter = chapter),
          );
        },
      ),
    );

    // At normal sizes the book's name stays put above the scrolling grid. At
    // the enlarged ones it would take the whole sheet and leave the grid no
    // room to scroll, so it scrolls along with the chapters instead.
    final headerScrolls = ScrollAwayHeader.headerScrolls(context);

    return SafeArea(
      child: ConstrainedBox(
        // Capped so Salmos' 150 chapters scroll inside the sheet instead of
        // pushing it past the top of the screen.
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
        child: headerScrolls
            ? CustomScrollView(
                shrinkWrap: true,
                slivers: [
                  SliverToBoxAdapter(child: header),
                  const SliverToBoxAdapter(child: Divider(height: 1)),
                  grid,
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  const Divider(height: 1),
                  Flexible(child: CustomScrollView(shrinkWrap: true, slivers: [grid])),
                ],
              ),
      ),
    );
  }
}

/// Second step: the passage. First "¿desde qué versículo?" (or "Desde el
/// principio" for the whole chapter), then "¿hasta cuál?", so a reading
/// like Salmos 3:1-8 is picked in four taps.
class _VerseStep extends ConsumerStatefulWidget {
  const _VerseStep({required this.book, required this.chapter, required this.onBack});

  final String book;
  final int chapter;
  final VoidCallback onBack;

  @override
  ConsumerState<_VerseStep> createState() => _VerseStepState();
}

class _VerseStepState extends ConsumerState<_VerseStep> {
  /// Set once the first verse has been tapped: the grid then asks for the
  /// last one.
  int? _from;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final book = widget.book;
    final chapter = widget.chapter;
    final numbers = ref.watch(bibleBookProvider(book)).maybeWhen(
          data: (verses) => [
            for (final verse in verses)
              if (verse.chapter == chapter) verse.number,
          ],
          orElse: () => const <int>[],
        );

    final from = _from;
    final choosingEnd = from != null;
    final options = choosingEnd ? numbers.where((n) => n >= from).toList() : numbers;

    void finish(int? first, int? last) =>
        Navigator.of(context).pop<BiblePlace>((chapter: chapter, verse: first, toVerse: last));

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            choosingEnd
                ? '$book $chapter: desde el $from, ¿hasta qué versículo?'
                : '$book $chapter: ¿desde qué versículo?',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          if (choosingEnd)
            FilledButton.icon(
              onPressed: numbers.isEmpty ? null : () => finish(from, numbers.last),
              icon: const Icon(Icons.last_page_rounded),
              label: const Text('Hasta el final del capítulo'),
            )
          else
            FilledButton.icon(
              onPressed: () => finish(null, null),
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('Desde el principio'),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: choosingEnd ? () => setState(() => _from = null) : widget.onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text(choosingEnd ? 'Cambiar el primero' : 'Cambiar capítulo'),
            ),
          ),
        ],
      ),
    );

    final cellExtent = max(64.0, MediaQuery.textScalerOf(context).scale(15) * 2.6);
    final grid = SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: cellExtent,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1,
        ),
        itemCount: options.length,
        itemBuilder: (context, index) {
          final number = options[index];
          return _ChapterCell(
            chapter: number,
            // The first verse stays filled in while the last is chosen.
            isCurrent: number == from,
            isRead: false,
            onTap: () => choosingEnd ? finish(from, number) : setState(() => _from = number),
          );
        },
      ),
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: CustomScrollView(
          // A new key per phase: the "hasta" grid starts at the top instead
          // of wherever the "desde" grid had been scrolled to.
          key: ValueKey(from),
          shrinkWrap: true,
          slivers: [SliverToBoxAdapter(child: header), grid],
        ),
      ),
    );
  }
}

/// One numbered cell — a chapter in the first step, a verse in the second.
class _ChapterCell extends StatelessWidget {
  const _ChapterCell({
    required this.chapter,
    required this.isCurrent,
    required this.isRead,
    required this.onTap,
  });

  final int chapter;
  final bool isCurrent;
  final bool isRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Three states, distinguished by fill and weight rather than colour
    // alone, so they stay legible in both themes and to colour-blind readers.
    final Color background;
    final Color foreground;
    if (isCurrent) {
      background = colorScheme.primary;
      foreground = colorScheme.onPrimary;
    } else if (isRead) {
      background = colorScheme.primary.withValues(alpha: 0.16);
      foreground = colorScheme.primary;
    } else {
      background = AppTheme.panelBackground(colorScheme);
      foreground = colorScheme.onSurfaceVariant;
    }

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            border: isCurrent || isRead
                ? null
                : Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '$chapter',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isCurrent || isRead ? FontWeight.w800 : FontWeight.w600,
                  color: foreground,
                ),
              ),
              if (isRead && !isCurrent)
                Positioned(
                  right: 4,
                  top: 3,
                  child: Icon(Icons.check, size: 11, color: foreground),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
