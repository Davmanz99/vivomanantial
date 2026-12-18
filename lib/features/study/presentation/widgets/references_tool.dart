import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/study_place.dart';
import '../../domain/study_resources.dart';
import '../providers/study_providers.dart';
import 'passage_dialog.dart';
import 'study_sources.dart';

/// The other passages that speak to the selected verse.
class ReferencesTool extends ConsumerWidget {
  const ReferencesTool({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(studyPlaceProvider);
    final verse = place.verse;
    if (verse == null) {
      return const PickVerse('Toca un versículo para ver los pasajes relacionados.');
    }

    return AsyncValueView(
      value: ref.watch(bookReferencesProvider(place.bookNumber)),
      data: (context, book) {
        final references = book['${place.chapter}:$verse'] ?? const <CrossReference>[];
        return ListView(
          key: ValueKey(place),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            SectionHeading(title: 'Pasajes relacionados con ${place.label}'),
            const SizedBox(height: 10),
            if (references.isEmpty) const Text('No hay referencias para este versículo.'),
            for (final reference in references) _ReferenceRow(reference),
            const StudySourceNote('OpenBible.info, por votos de los lectores'),
          ],
        );
      },
    );
  }
}

class _ReferenceRow extends ConsumerWidget {
  const _ReferenceRow(this.reference);

  final CrossReference reference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final place = placeOfCode(reference.start);
    if (place == null) return const SizedBox.shrink();

    final book = ref.watch(bibleBookProvider(place.book)).valueOrNull;
    final text = book == null
        ? '…'
        : versesOfPassage(book, reference.start, reference.end)
            .map((verse) => verse.text.replaceAll('\n', ' '))
            .join(' ');

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        passageLabel(reference.start, reference.end),
        style: TextStyle(fontWeight: FontWeight.w700, color: colors.primary),
      ),
      subtitle: Text(
        text,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: ref.watch(readerFontSizeProvider) - 2,
          height: 1.5,
          color: colors.onSurface,
          fontFamilyFallback: AppTheme.scriptureFontFallback,
        ),
      ),
      onTap: () => PassageDialog.show(context, start: reference.start, end: reference.end),
    );
  }
}

/// What the verse-by-verse tools show until a verse is chosen.
class PickVerse extends StatelessWidget {
  const PickVerse(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.touch_app_outlined, size: 44, color: colors.outline),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
