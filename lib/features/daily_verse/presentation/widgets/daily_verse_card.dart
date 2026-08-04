import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../bible/domain/bible_reference_parser.dart';
import '../../../favorites/domain/entities/saved_item.dart';
import '../../../favorites/domain/saved_verse.dart';
import '../../../favorites/presentation/providers/saved_items_providers.dart';
import '../../domain/entities/daily_verse.dart';
import '../providers/daily_verse_providers.dart';

/// The home screen's hero: the day's verse set in serif over a gradient
/// drawn from the active palette's primary and tertiary colors, so it reads
/// as a featured panel without shipping any background imagery.
class DailyVerseCard extends ConsumerWidget {
  const DailyVerseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verse = ref.watch(todayVerseProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final onGradient = colorScheme.onPrimary;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 170),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorScheme.primary, colorScheme.tertiary],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'VERSÍCULO DEL DÍA',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: onGradient.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 14),
          Theme(
            data: Theme.of(context).copyWith(
              progressIndicatorTheme: ProgressIndicatorThemeData(color: onGradient),
            ),
            child: AsyncValueView(
              value: verse,
              data: (context, verse) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '“${verse.text}”',
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      fontFamilyFallback: AppTheme.scriptureFontFallback,
                      color: onGradient,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '— ${verse.reference}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: onGradient.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      _DailyVerseActions(verse: verse, tint: onGradient),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Save / copy / share, inline on the card. This is the one verse every
/// reader sees without navigating anywhere, so it is where sharing is most
/// likely to actually happen.
class _DailyVerseActions extends ConsumerWidget {
  const _DailyVerseActions({required this.verse, required this.tint});

  final DailyVerse verse;
  final Color tint;

  /// `null` when the reference can't be resolved to a book/chapter/verse —
  /// the entry would have nowhere to navigate, so the save action is hidden
  /// rather than saved broken. Copy and share still work.
  SavedItem? _savedItem() {
    final citation = parseVerseCitation(verse.reference);
    if (citation == null) return null;
    return savedVerse(
      book: citation.book,
      chapter: citation.chapter,
      number: citation.verse,
      text: verse.text,
    );
  }

  String _shareText() => ShareService.compose(body: verse.text, reference: verse.reference);

  void _confirm(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = _savedItem();
    final isSaved = item != null && ref.watch(isSavedProvider(item.key));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item != null)
          IconButton(
            visualDensity: VisualDensity.compact,
            color: tint,
            icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border, size: 20),
            tooltip: isSaved ? 'Quitar de guardados' : 'Guardar',
            onPressed: () {
              final nowSaved = ref.read(savedItemsProvider.notifier).toggle(item);
              _confirm(context, nowSaved ? 'Guardado' : 'Quitado de guardados');
            },
          ),
        IconButton(
          visualDensity: VisualDensity.compact,
          color: tint,
          icon: const Icon(Icons.copy_outlined, size: 20),
          tooltip: 'Copiar',
          onPressed: () {
            ShareService.copy(_shareText());
            _confirm(context, 'Copiado');
          },
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          color: tint,
          icon: const Icon(Icons.share_outlined, size: 20),
          tooltip: 'Compartir',
          onPressed: () => ShareService.share(_shareText(), subject: verse.reference),
        ),
      ],
    );
  }
}
