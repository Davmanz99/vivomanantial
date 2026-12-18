import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/missing_content.dart';
import '../../../../shared/widgets/reader_chrome.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../../shared/widgets/share_button.dart';
import '../../../../shared/widgets/study_layout.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../bible/presentation/widgets/bible_reference_text.dart';
import '../../../favorites/domain/entities/saved_item.dart';
import '../../../favorites/presentation/widgets/save_button.dart';
import '../../../notes/presentation/widgets/notes_section.dart';
import '../../../study/domain/study_class.dart';
import '../../../study/presentation/widgets/study_class_button.dart';
import '../../domain/entities/lesson.dart';
import '../providers/lesson_providers.dart';

class LessonDetailPage extends ConsumerWidget {
  const LessonDetailPage({required this.lessonId, this.initialLesson, super.key});

  final String lessonId;

  /// The lesson the list already had in hand, passed through the route as a
  /// shortcut. When absent — a saved item, a link, a restored route — the
  /// page resolves [lessonId] through the repository instead.
  final Lesson? initialLesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lesson = initialLesson;
    if (lesson != null) return _LessonView(lesson: lesson);

    return ref.watch(lessonByIdProvider(lessonId)).when(
          data: (resolved) => resolved == null
              ? const MissingContent(
                  title: 'Lección no disponible',
                  message: 'Esta lección ya no está en el temario.',
                  fallbackLocation: '/lessons',
                )
              : _LessonView(lesson: resolved),
          loading: () => const LoadingScaffold(fallbackLocation: '/lessons'),
          error: (error, _) => MissingContent(
            title: 'No se pudo cargar la lección',
            message: '$error',
            fallbackLocation: '/lessons',
          ),
        );
  }
}

/// A lesson, read the way a chapter or a hymn is read: the app's name in the
/// bar, the lesson's own title in the body under the same toolbar, and saving
/// and sharing in that toolbar rather than as two icons in the app bar.
class _LessonView extends ConsumerWidget {
  const _LessonView({required this.lesson});

  final Lesson lesson;

  String _shareText() {
    final buffer = StringBuffer()
      ..writeln(lesson.title)
      ..writeln('${lesson.date} · ${lesson.reference}');
    final centralTruth = lesson.centralTruth;
    if (centralTruth != null) buffer.writeln('Verdad central: $centralTruth');
    buffer.writeln();
    for (var index = 0; index < lesson.points.length; index++) {
      buffer.writeln('${index + 1}. ${lesson.points[index]}');
    }
    return ShareService.compose(body: buffer.toString().trimRight(), heading: 'TEMARIO');
  }

  SavedItem _savedItem() => SavedItem(
        type: SavedItemType.lesson,
        id: lesson.id,
        title: lesson.title,
        subtitle: '${lesson.date} · ${lesson.reference}',
        route: '/lessons/${Uri.encodeComponent(lesson.id)}',
        savedAt: DateTime.now(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final savedItem = _savedItem();

    // The size the Bible, the hymnal and the apuntes are read at, so the
    // toolbar's zoom means the same thing here as everywhere else.
    final fontSize = ref.watch(readerFontSizeProvider);
    final fontController = ref.read(readerFontSizeProvider.notifier);

    final factStyle = TextStyle(
      fontSize: fontSize * 0.85,
      height: 1.45,
      color: colorScheme.onSurface,
    );
    final pointStyle = TextStyle(
      fontSize: fontSize,
      height: 1.6,
      fontFamilyFallback: AppTheme.scriptureFontFallback,
      color: colorScheme.onSurface,
    );

    final centralTruth = lesson.centralTruth;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/lessons'),
        title: const Text('Vivo Manantial'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          ReaderToolbar(
            onIncrease: fontController.increase,
            onDecrease: fontController.decrease,
            actions: [
              StudyClassButton(studyClass: StudyClass.lesson(lesson)),
              SaveButton(item: savedItem, saveTooltip: 'Guardar lección'),
              ShareButton(textBuilder: _shareText, subject: lesson.title),
            ],
          ),
          const SizedBox(height: 26),
          ReaderTitle(
            eyebrow: 'Temario',
            title: lesson.title,
            subtitle: lesson.date,
          ),
          const SizedBox(height: 22),
          // The date is already under the title, so the panel carries only
          // what the title cannot.
          StudyFactsPanel(
            facts: [
              StudyFact(
                icon: Icons.menu_book_outlined,
                label: 'Lección',
                value: BibleReferenceText(lesson.reference, style: factStyle),
              ),
              if (centralTruth != null)
                StudyFact(
                  icon: Icons.lightbulb_outline,
                  label: 'Verdad central',
                  value: Text(centralTruth, style: factStyle),
                ),
            ],
          ),
          const SizedBox(height: 26),
          const SectionHeading(title: 'Temas'),
          const SizedBox(height: 6),
          for (var index = 0; index < lesson.points.length; index++)
            StudyPointRow(
              number: index + 1,
              child: BibleReferenceText(lesson.points[index], style: pointStyle),
            ),
          const SizedBox(height: 26),
          NotesSection(contentKey: savedItem.key, title: lesson.title),
        ],
      ),
    );
  }
}
