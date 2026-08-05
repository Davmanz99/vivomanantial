import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/reader_chrome.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../bible/domain/bible_reader_route.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/entities/tagged_verse.dart';
import '../../domain/strong_code.dart';
import '../providers/strong_providers.dart';
import '../widgets/strong_rows.dart';
import '../widgets/strong_source_note.dart';
import '../widgets/tagged_verse_text.dart';
import 'strong_dictionary_page.dart';

/// One verse, word by word: which Hebrew or Greek word each Spanish phrase
/// translates, and what it means.
///
/// A screen of its own rather than a sheet over the reader. Following a word
/// into its definition, and that definition into a related word, is a chain
/// several steps long — it needs a back stack, which a sheet doesn't have.
class StrongVersePage extends ConsumerWidget {
  const StrongVersePage({
    required this.book,
    required this.chapter,
    required this.verse,
    super.key,
  });

  final String book;
  final int chapter;
  final int verse;

  String get _reference => '$book $chapter:$verse';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagged = ref.watch(strongVerseProvider((book: book, chapter: chapter, verse: verse)));

    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(
          fallbackLocation: bibleReaderRoute(book: book, chapter: chapter, verse: verse),
        ),
        title: const Text('Vivo Manantial'),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book_outlined),
            tooltip: 'Diccionario Strong',
            onPressed: () => context.push(StrongDictionaryPage.route),
          ),
        ],
      ),
      body: AsyncValueView(
        value: tagged,
        data: (context, verseData) => verseData == null
            ? _Unavailable(reference: _reference)
            : _VerseBody(reference: _reference, verse: verseData),
      ),
    );
  }
}

/// Shown for the handful of verses no number could be carried onto — where
/// the 1960 wording moved too far from the tagged edition for the alignment
/// to be sure of anything. Rare enough to be worth a plain explanation and no
/// workaround.
class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.translate, size: 48, color: colorScheme.outline),
            const SizedBox(height: 14),
            Text(
              'Sin palabras etiquetadas para $reference',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'No se pudo asociar ninguna palabra original a este versículo. '
              'Prueba con el anterior o el siguiente.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, height: 1.5, color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerseBody extends ConsumerWidget {
  const _VerseBody({required this.reference, required this.verse});

  final String reference;
  final TaggedVerse verse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final fontSize = ref.watch(readerFontSizeProvider);
    final words = verse.taggedWords;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        PageHeader(
          eyebrow: 'Palabras originales',
          title: reference,
          subtitle: '${words.length} ${words.length == 1 ? 'palabra' : 'palabras'} '
              'con número de Strong',
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          decoration: BoxDecoration(
            color: AppTheme.panelBackground(colorScheme),
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading(title: 'Reina-Valera 1960'),
              const SizedBox(height: 4),
              Text(
                'Toca una palabra subrayada para ver su definición.',
                style: TextStyle(fontSize: 12.5, color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              ReaderToolbar(
                onIncrease: ref.read(readerFontSizeProvider.notifier).increase,
                onDecrease: ref.read(readerFontSizeProvider.notifier).decrease,
              ),
              const SizedBox(height: 14),
              TaggedVerseText(
                verse: verse,
                fontSize: fontSize,
                onTapWord: (code) => context.push(strongEntryRoute(code)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const SectionHeading(title: 'Palabra por palabra'),
        const SizedBox(height: 12),
        for (final word in words) ...[
          StrongWordRow(word: word),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 10),
        const StrongSourceNote(),
      ],
    );
  }
}
