import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/bible_reader_route.dart';
import '../providers/bible_providers.dart';
import '../providers/reading_progress_providers.dart';

/// The reading plan, on the home screen.
///
/// Reports progress through **the book you are reading**, not the whole
/// Bible. Six chapters of Mateo is 21% of a book you can finish this week;
/// the same six chapters counted against 1189 is 0.5%, which makes real
/// effort look like nothing and quietly talks you out of continuing.
///
/// It is not a schedule to enrol in either — it is what you have actually
/// marked as read, so there is nothing to set up before it works.
class ReadingPlanCard extends ConsumerWidget {
  const ReadingPlanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastRead = ref.watch(readingPositionProvider);
    final colorScheme = Theme.of(context).colorScheme;

    // Nowhere to resume yet: the Biblia row below already leads where this
    // card would point, so an empty version of it would only take up space.
    if (lastRead == null) return const SizedBox.shrink();

    final book = lastRead.book;
    final summary = ref.watch(bookSummaryProvider(book));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(colorScheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
          color: summary.isComplete
              ? colorScheme.primary.withValues(alpha: 0.4)
              : colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                summary.isComplete ? Icons.check_circle : Icons.menu_book_outlined,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'TU LECTURA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            book,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: summary.fraction,
              minHeight: 8,
              backgroundColor: colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            summary.isComplete
                ? '¡Terminaste $book!'
                : '${summary.read} de ${summary.total} capítulos · '
                    '${formatPercent(summary.fraction)}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: summary.isComplete ? FontWeight.w700 : FontWeight.w500,
              color: summary.isComplete ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: Text(
                lastRead.chapter == null
                    ? 'Continuar en $book'
                    : 'Continuar en $book ${lastRead.chapter}',
              ),
              onPressed: () => context.push(
                bibleReaderRoute(book: book, chapter: lastRead.chapter ?? 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
