import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/bible_books.dart';
import '../providers/reading_progress_providers.dart';

/// The chapter grid.
///
/// Replaces a dialog that asked the reader to type a chapter number: that
/// required knowing how many chapters the book has, offered no way to browse,
/// and silently accepted numbers that don't exist. A grid shows the whole
/// book at a glance and doubles as the progress view — read chapters are
/// filled in, so you can see how far you've got without leaving the reader.
class ChapterPickerSheet extends ConsumerWidget {
  const ChapterPickerSheet({
    required this.book,
    required this.currentChapter,
    super.key,
  });

  final String book;
  final int? currentChapter;

  /// Returns the chosen chapter, or `null` if the sheet was dismissed.
  static Future<int?> show(
    BuildContext context, {
    required String book,
    int? currentChapter,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => ChapterPickerSheet(book: book, currentChapter: currentChapter),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final chapterCount = chapterCountOf(book);
    final readChapters = ref.watch(readChaptersProvider);
    final readCount = ref.watch(bookProgressProvider(book));

    return SafeArea(
      child: ConstrainedBox(
        // Capped so Salmos' 150 chapters scroll inside the sheet instead of
        // pushing it past the top of the screen.
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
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
                      onPressed: () =>
                          ref.read(readChaptersProvider.notifier).clearBook(book),
                      child: const Text('Reiniciar'),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: GridView.builder(
                padding: const EdgeInsets.all(20),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 64,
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
                    onTap: () => Navigator.of(context).pop(chapter),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
