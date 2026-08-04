import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/missing_content.dart';
import '../../../../shared/widgets/share_button.dart';
import '../../../bible/presentation/widgets/bible_reference_text.dart';
import '../../../favorites/domain/entities/saved_item.dart';
import '../../../favorites/presentation/widgets/save_button.dart';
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

class _LessonView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/lessons'),
        title: Text(
          lesson.title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          SaveButton(item: _savedItem()),
          ShareButton(textBuilder: _shareText, subject: lesson.title),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Fecha: ${lesson.date}', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            BibleReferenceText(
              'Lección: ${lesson.reference}',
              style: textTheme.titleLarge,
            ),
            if (lesson.centralTruth != null) ...[
              const SizedBox(height: 8),
              Text('Verdad Central: ${lesson.centralTruth}', style: textTheme.titleLarge),
            ],
            const SizedBox(height: 16),
            Text(
              'Temas:',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            for (var index = 0; index < lesson.points.length; index++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Text('${index + 1}.', style: textTheme.titleLarge),
                title: BibleReferenceText(
                  lesson.points[index],
                  style: textTheme.titleLarge,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
