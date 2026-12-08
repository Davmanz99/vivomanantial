import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../bible/domain/verse_range.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../theme/accessible_style.dart';
import '../widgets/big_message.dart';
import '../widgets/big_widgets.dart';

String bigFromVerseRoute(String book, int chapter) =>
    '/libro/${Uri.encodeComponent(book)}/$chapter/desde';

String bigToVerseRoute(String book, int chapter, int from) =>
    '/libro/${Uri.encodeComponent(book)}/$chapter/hasta/$from';

/// The verse numbers of one chapter, in order — what both pickers offer.
final _chapterVerseNumbersProvider =
    FutureProvider.autoDispose.family<List<int>, (String, int)>((ref, key) async {
  final (book, chapter) = key;
  final verses = await ref.watch(bibleBookProvider(book).future);
  return [
    for (final verse in verses)
      if (verse.chapter == chapter) verse.number,
  ];
});

/// First step: a grid of the chapter's verse numbers, "¿desde cuál?".
///
/// Pops with the [VerseRange] the next step picked, so the reader that
/// pushed it gets both ends at once.
class BigFromVersePage extends ConsumerWidget {
  const BigFromVersePage({super.key, required this.book, required this.chapter});

  final String book;
  final int chapter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = AccessibleStyle.of(context);

    return BigPage(
      title: '$book $chapter\n¿Desde qué versículo?',
      body: ref.watch(_chapterVerseNumbersProvider((book, chapter))).when(
            loading: () => const BigMessage(text: 'Cargando…'),
            error: (_, __) => const BigMessage(text: 'No se pudo abrir este capítulo.'),
            data: (numbers) => numbers.isEmpty
                ? const BigMessage(text: 'Este capítulo no existe.')
                : BigGrid(
                    minTileWidth: style.buttonHeight * 1.3,
                    itemCount: numbers.length,
                    itemBuilder: (context, index) => BigButton(
                      label: '${numbers[index]}',
                      center: true,
                      singleLine: true,
                      onPressed: () async {
                        final range = await context.push<VerseRange>(
                          bigToVerseRoute(book, chapter, numbers[index]),
                        );
                        if (range != null && context.mounted) context.pop(range);
                      },
                    ),
                  ),
          ),
    );
  }
}

/// Second step: "¿hasta cuál?", offering only the verses from [from] on,
/// with "hasta el final" as the first, biggest choice.
class BigToVersePage extends ConsumerWidget {
  const BigToVersePage({
    super.key,
    required this.book,
    required this.chapter,
    required this.from,
  });

  final String book;
  final int chapter;
  final int from;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = AccessibleStyle.of(context);

    return BigPage(
      title: 'Desde el versículo $from\n¿Hasta cuál?',
      body: ref.watch(_chapterVerseNumbersProvider((book, chapter))).when(
            loading: () => const BigMessage(text: 'Cargando…'),
            error: (_, __) => const BigMessage(text: 'No se pudo abrir este capítulo.'),
            data: (numbers) {
              final options = numbers.where((number) => number >= from).toList();
              if (options.isEmpty) {
                return const BigMessage(text: 'Ese versículo no existe.');
              }

              return BigGrid(
                minTileWidth: style.buttonHeight * 1.3,
                itemCount: options.length,
                header: Padding(
                  padding: EdgeInsets.only(bottom: style.gap * 1.5),
                  child: BigButton(
                    label: 'Leer hasta el final del capítulo',
                    icon: Icons.volume_up_rounded,
                    onPressed: () => context.pop<VerseRange>((from: from, to: options.last)),
                  ),
                ),
                itemBuilder: (context, index) => BigButton(
                  label: '${options[index]}',
                  center: true,
                  singleLine: true,
                  outlined: true,
                  onPressed: () => context.pop<VerseRange>((from: from, to: options[index])),
                ),
              );
            },
          ),
    );
  }
}
