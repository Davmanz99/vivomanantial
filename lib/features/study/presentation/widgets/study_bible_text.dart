import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../bible/domain/bible_reader_route.dart';
import '../../../bible/domain/entities/bible_verse.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../bible/presentation/widgets/verse_actions_sheet.dart';
import '../../../notes/presentation/providers/verse_notes_providers.dart';
import '../../../notes/presentation/widgets/verse_note_card.dart';
import '../../domain/study_place.dart';
import '../providers/study_providers.dart';

/// The open chapter. Tapping a verse makes it the one every tool looks at.
class StudyBibleText extends ConsumerStatefulWidget {
  const StudyBibleText({super.key});

  @override
  ConsumerState<StudyBibleText> createState() => _StudyBibleTextState();
}

class _StudyBibleTextState extends ConsumerState<StudyBibleText> {
  final _selectedKey = GlobalKey();

  /// The place last brought into view, so tapping a verse doesn't also move
  /// the page under the finger.
  StudyPlace? _shown;

  void _tap(int verse) {
    ref.read(studyPlaceProvider.notifier).toggleVerse(verse);
    _shown = ref.read(studyPlaceProvider);
  }

  void _bringIntoView(StudyPlace place) {
    if (_shown == place) return;
    _shown = place;
    if (place.verse == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _selectedKey.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: 0.3);
    });
  }

  /// Opens the note of [verse] among the tools, beside the text.
  void _writeNote(int verse) {
    ref.read(studyPlaceProvider.notifier).selectVerse(verse);
    _shown = ref.read(studyPlaceProvider);
    ref.read(studyToolProvider.notifier).state = StudyTool.journal;
    ref.read(studyTextVisibleProvider.notifier).state = false;
  }

  void _showActions(BibleVerse verse) {
    VerseActionsSheet.show(
      context,
      verse: verse,
      onNote: () => _writeNote(verse.number),
      onListen: () => context.push(bibleReaderRoute(
        book: verse.book,
        chapter: verse.chapter,
        verse: verse.number,
        play: true,
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final place = ref.watch(studyPlaceProvider);
    final size = ref.watch(readerFontSizeProvider);
    final colors = Theme.of(context).colorScheme;
    final chapter = (book: place.book, chapter: place.chapter);
    final withNote = {
      for (final note in ref.watch(chapterVerseNotesProvider(chapter))) note.at.verse,
    };

    return AsyncValueView(
      value: ref.watch(bibleBookProvider(place.book)),
      data: (context, book) {
        _bringIntoView(place);
        return SingleChildScrollView(
          key: ValueKey(place.chapterLabel),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Text(
                      '${place.chapterLabel} · Reina-Valera 1960',
                      style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
                    ),
                  ),
                  for (final verse in book)
                    if (verse.chapter == place.chapter)
                      _VerseRow(
                        key: verse.number == place.verse ? _selectedKey : null,
                        verse: verse,
                        size: size,
                        selected: verse.number == place.verse,
                        hasNote: withNote.contains(verse.number),
                        onTap: () => _tap(verse.number),
                        onNote: () => _writeNote(verse.number),
                        onActions: () => _showActions(verse),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VerseRow extends StatelessWidget {
  const _VerseRow({
    required this.verse,
    required this.size,
    required this.selected,
    required this.hasNote,
    required this.onTap,
    required this.onNote,
    required this.onActions,
    super.key,
  });

  final BibleVerse verse;
  final double size;
  final bool selected;
  final bool hasNote;
  final VoidCallback onTap;
  final VoidCallback onNote;
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colors.primaryContainer.withValues(alpha: 0.6) : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        onTap: onTap,
        onLongPress: onActions,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: '${verse.number}  ',
                      style: TextStyle(
                        fontSize: size * 0.72,
                        fontWeight: FontWeight.w800,
                        color: colors.primary,
                      ),
                    ),
                    TextSpan(text: verse.text),
                    if (hasNote) verseNoteMark(colors.primary, size),
                  ]),
                  style: TextStyle(
                    fontSize: size,
                    height: 1.6,
                    color: colors.onSurface,
                    fontFamilyFallback: AppTheme.scriptureFontFallback,
                  ),
                ),
              ),
              if (selected) ...[
                IconButton(
                  icon: const Icon(Icons.edit_note, size: 22),
                  tooltip: hasNote ? 'Ver mi nota' : 'Escribir una nota',
                  visualDensity: VisualDensity.compact,
                  onPressed: onNote,
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert, size: 20),
                  tooltip: 'Guardar, copiar o escuchar',
                  visualDensity: VisualDensity.compact,
                  onPressed: onActions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
