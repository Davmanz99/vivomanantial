import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../bible/domain/entities/bible_verse.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/study_place.dart';
import '../providers/study_providers.dart';

/// The verses of a passage from one book, as far as a citation reaches.
List<BibleVerse> versesOfPassage(List<BibleVerse> book, int start, int end) {
  final from = start % 1000000;
  // A whole chapter is cited as ending on verse zero.
  final to = end % 1000 == 0 ? end % 1000000 + 999 : end % 1000000;
  return [
    for (final verse in book)
      if (verse.chapter * 1000 + verse.number case final at when at >= from && at <= to) verse,
  ];
}

/// A cited passage in a small window over the desk.
class PassageDialog extends ConsumerWidget {
  const PassageDialog({required this.start, required this.end, super.key});

  final int start;
  final int end;

  static Future<void> show(BuildContext context, {required int start, required int end}) {
    return showDialog<void>(
      context: context,
      builder: (context) => PassageDialog(start: start, end: end),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final place = placeOfCode(start);
    final size = ref.watch(readerFontSizeProvider);

    return AlertDialog(
      title: Text(place == null ? 'Cita no encontrada' : passageLabel(start, end)),
      content: place == null
          ? const Text('Esta cita no corresponde a ningún pasaje de la Reina-Valera.')
          : SizedBox(
              width: 520,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380, minHeight: 60),
                child: AsyncValueView(
                  value: ref.watch(bibleBookProvider(place.book)),
                  data: (context, book) {
                    final verses = versesOfPassage(book, start, end);
                    if (verses.isEmpty) {
                      return const Text('La Reina-Valera 1960 numera este pasaje de otra manera.');
                    }
                    return SingleChildScrollView(
                      child: SelectableText.rich(
                        TextSpan(children: [
                          for (final verse in verses) ...[
                            TextSpan(
                              text: '${verse.number} ',
                              style: TextStyle(
                                fontSize: size * 0.7,
                                fontWeight: FontWeight.w800,
                                color: colors.primary,
                              ),
                            ),
                            TextSpan(text: '${verse.text} '),
                          ],
                        ]),
                        style: TextStyle(
                          fontSize: size,
                          height: 1.6,
                          fontFamilyFallback: AppTheme.scriptureFontFallback,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
        if (place != null)
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(studyPlaceProvider.notifier).open(place);
              ref.read(studyTextVisibleProvider.notifier).state = true;
            },
            child: const Text('Ir al pasaje'),
          ),
      ],
    );
  }
}
