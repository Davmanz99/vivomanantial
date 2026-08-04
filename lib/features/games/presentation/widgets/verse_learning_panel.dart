import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../bible/domain/bible_reader_route.dart';
import '../../../bible/domain/entities/bible_verse.dart';
import '../../../favorites/domain/saved_verse.dart';
import '../../../favorites/presentation/providers/saved_items_providers.dart';
import '../providers/game_providers.dart';

/// The part of a game that teaches: the explanation behind an answer and,
/// under it, the verse it comes from — read from the app's own Bible, opened
/// in the reader with a tap, and savable like any other verse.
///
/// Only shown where the clock is stopped (after answering, and in the
/// summary), so following a reference never costs the player the round.
class VerseLearningPanel extends StatelessWidget {
  const VerseLearningPanel({this.reference, this.explanation, super.key});

  final String? reference;
  final String? explanation;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasExplanation = explanation != null && explanation!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasExplanation)
          Text(
            explanation!,
            style: TextStyle(fontSize: 14, height: 1.5, color: colorScheme.onSurfaceVariant),
          ),
        if (hasExplanation && reference != null) const SizedBox(height: 12),
        if (reference != null) _VerseCard(reference: reference!),
      ],
    );
  }
}

class _VerseCard extends ConsumerWidget {
  const _VerseCard({required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verse = ref.watch(verseLookupProvider(reference));

    return verse.when(
      loading: () => const _VersePlaceholder(),
      // A citation the reader can't resolve is worth nothing to show; the
      // explanation above already carries the teaching.
      error: (_, __) => const SizedBox.shrink(),
      data: (verse) => verse == null ? const SizedBox.shrink() : _VerseBody(verse: verse),
    );
  }
}

class _VersePlaceholder extends StatelessWidget {
  const _VersePlaceholder();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: 72,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

class _VerseBody extends ConsumerWidget {
  const _VerseBody({required this.verse});

  final BibleVerse verse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final item = savedVerse(
      book: verse.book,
      chapter: verse.chapter,
      number: verse.number,
      text: verse.text,
    );
    final isSaved = ref.watch(isSavedProvider(item.key));

    void openInBible() {
      context.push(bibleReaderRoute(
        book: verse.book,
        chapter: verse.chapter,
        verse: verse.number,
      ));
    }

    return Material(
      color: colorScheme.primary.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        onTap: openInBible,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.menu_book_outlined, size: 16, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      verse.reference,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border, size: 20),
                    color: colorScheme.primary,
                    tooltip: isSaved ? 'Quitar de guardados' : 'Guardar versículo',
                    onPressed: () {
                      final nowSaved = ref.read(savedItemsProvider.notifier).toggle(item);
                      final messenger = ScaffoldMessenger.of(context);
                      messenger.hideCurrentSnackBar();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(nowSaved ? 'Guardado' : 'Quitado de guardados'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.share_outlined, size: 20),
                    color: colorScheme.primary,
                    tooltip: 'Compartir',
                    onPressed: () => ShareService.share(
                      ShareService.compose(body: verse.text, reference: verse.reference),
                      subject: verse.reference,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 2, 8, 6),
                child: Text(
                  verse.text,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.55,
                    fontFamilyFallback: AppTheme.scriptureFontFallback,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Text(
                      'Abrir en la Biblia',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 16, color: colorScheme.primary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
