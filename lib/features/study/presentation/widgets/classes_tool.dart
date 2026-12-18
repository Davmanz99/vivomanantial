import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../../shared/widgets/study_layout.dart';
import '../../../bible/domain/bible_reference_parser.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../bible/presentation/widgets/bible_reference_text.dart';
import '../../../notes/presentation/widgets/notes_section.dart';
import '../../domain/study_class.dart';
import '../../domain/study_place.dart';
import '../providers/study_providers.dart';

/// The temario and the Expositor beside the text: the classes on the open
/// chapter, all the others, and the one being studied.
class ClassesTool extends ConsumerStatefulWidget {
  const ClassesTool({super.key});

  @override
  ConsumerState<ClassesTool> createState() => _ClassesToolState();
}

class _ClassesToolState extends ConsumerState<ClassesTool> {
  final _search = TextEditingController();
  StudyClassKind _kind = StudyClassKind.lesson;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(openClassProvider);

    return AsyncValueView(
      value: ref.watch(studyClassesProvider),
      data: (context, classes) {
        for (final one in classes) {
          if (one.key == open) return _ClassView(key: ValueKey(one.key), studyClass: one);
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  SegmentedButton<StudyClassKind>(
                    showSelectedIcon: false,
                    segments: [
                      for (final kind in StudyClassKind.values)
                        ButtonSegment(value: kind, label: Text(kind.label)),
                    ],
                    selected: {_kind},
                    onSelectionChanged: (chosen) => setState(() => _kind = chosen.single),
                  ),
                  SearchField(
                    controller: _search,
                    hintText: 'Buscar por título, cita o punto...',
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            Expanded(child: _list([for (final one in classes) if (one.kind == _kind) one])),
          ],
        );
      },
    );
  }

  Widget _list(List<StudyClass> classes) {
    final place = ref.watch(studyPlaceProvider);
    final query = _search.text.trim();

    final List<({String title, List<StudyClass> classes})> groups;
    if (query.isNotEmpty) {
      final found = classes.where((one) => one.matches(query)).toList();
      groups = [
        (title: found.length == 1 ? '1 resultado' : '${found.length} resultados', classes: found),
      ];
    } else {
      final split = splitPastMonths(classes, (one) => one.date);
      groups = [
        (
          title: 'Sobre ${place.chapterLabel}',
          classes: [
            for (final one in classes)
              if (one.chapters.contains((book: place.book, chapter: place.chapter))) one,
          ],
        ),
        (title: 'Este mes y los próximos', classes: split.current),
        (title: 'Clases pasadas', classes: split.archived),
      ];
    }

    final rows = <Widget>[
      for (final group in groups)
        if (group.classes.isNotEmpty || query.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SectionHeading(title: group.title),
          ),
          for (final one in group.classes)
            ContentRow(
              title: one.title,
              subtitle: '${one.date} · ${one.reading}',
              onTap: () => ref.read(openClassProvider.notifier).state = one.key,
            ),
        ],
    ];
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: rows.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) => rows[index],
    );
  }
}

class _ClassView extends ConsumerWidget {
  const _ClassView({required this.studyClass, super.key});

  final StudyClass studyClass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = ref.watch(readerFontSizeProvider);
    final colors = Theme.of(context).colorScheme;
    final fact = TextStyle(fontSize: size * 0.85, height: 1.45, color: colors.onSurface);
    final point = TextStyle(
      fontSize: size,
      height: 1.6,
      fontFamilyFallback: AppTheme.scriptureFontFallback,
      color: colors.onSurface,
    );

    // A citation opens in the text beside, with the class still in view.
    void open(BibleReference reference) {
      if (!StudyClass.chapterExists(reference)) return;
      ref
          .read(studyPlaceProvider.notifier)
          .open(StudyPlace(reference.book, reference.chapter, reference.verse));
      ref.read(studyTextVisibleProvider.notifier).state = true;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: TextButton.icon(
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Todas las clases'),
            onPressed: () => ref.read(openClassProvider.notifier).state = null,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryTag(label: studyClass.kind.label),
                const SizedBox(height: 8),
                Text(studyClass.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(studyClass.date, style: TextStyle(color: colors.onSurfaceVariant)),
                const SizedBox(height: 16),
                StudyFactsPanel(
                  facts: [
                    StudyFact(
                      icon: Icons.menu_book_outlined,
                      label: 'Lectura',
                      value: BibleReferenceText(studyClass.reading, style: fact, onOpen: open),
                    ),
                    if (studyClass.goldenText case final golden?)
                      StudyFact(
                        icon: Icons.auto_awesome_outlined,
                        label: 'Texto áureo',
                        value: BibleReferenceText(golden, style: fact, onOpen: open),
                      ),
                    if (studyClass.centralTruth case final truth?)
                      StudyFact(
                        icon: Icons.lightbulb_outline,
                        label: 'Verdad central',
                        value: Text(truth, style: fact),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionHeading(title: 'Puntos'),
                const SizedBox(height: 4),
                for (final (index, text) in studyClass.points.indexed)
                  StudyPointRow(
                    number: index + 1,
                    child: BibleReferenceText(text, style: point, onOpen: open),
                  ),
                const SizedBox(height: 20),
                NotesSection(contentKey: studyClass.key, title: studyClass.title),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Opens a class beside the Bible, at the passage it reads.
void studyOnDesk(WidgetRef ref, StudyClass studyClass) {
  ref.read(openClassProvider.notifier).state = studyClass.key;
  ref.read(studyToolProvider.notifier).state = StudyTool.classes;
  // On a narrow screen the class itself is what was asked for.
  ref.read(studyTextVisibleProvider.notifier).state = false;

  final reading = findBibleReferences(studyClass.reading).firstOrNull?.reference;
  if (reading != null && StudyClass.chapterExists(reading)) {
    ref
        .read(studyPlaceProvider.notifier)
        .open(StudyPlace(reading.book, reading.chapter, reading.verse));
  }
}
