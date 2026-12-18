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
import '../../domain/entities/expositor_class.dart';
import '../providers/expositor_providers.dart';

class ExpositorDetailPage extends ConsumerWidget {
  const ExpositorDetailPage({required this.classId, this.initialClass, super.key});

  final String classId;

  /// The class the list already had in hand, passed through the route as a
  /// shortcut. When absent — a saved item, a link, a restored route — the
  /// page resolves [classId] through the repository instead.
  final ExpositorClass? initialClass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expositorClass = initialClass;
    if (expositorClass != null) return _ExpositorView(expositorClass: expositorClass);

    return ref.watch(expositorByIdProvider(classId)).when(
          data: (resolved) => resolved == null
              ? const MissingContent(
                  title: 'Clase no disponible',
                  message: 'Esta clase ya no está en el Expositor.',
                  fallbackLocation: '/expositor',
                )
              : _ExpositorView(expositorClass: resolved),
          loading: () => const LoadingScaffold(fallbackLocation: '/expositor'),
          error: (error, _) => MissingContent(
            title: 'No se pudo cargar la clase',
            message: '$error',
            fallbackLocation: '/expositor',
          ),
        );
  }
}

/// A class, read the way a chapter or a hymn is read: the app's name in the
/// bar, the class's own title in the body under the same toolbar, and saving
/// and sharing in that toolbar rather than as two icons in the app bar.
class _ExpositorView extends ConsumerWidget {
  const _ExpositorView({required this.expositorClass});

  final ExpositorClass expositorClass;

  String _shareText() {
    final buffer = StringBuffer()
      ..writeln(expositorClass.title)
      ..writeln(expositorClass.date)
      ..writeln()
      ..writeln('Lectura en clase: ${expositorClass.classReading}')
      ..writeln('Texto áureo: ${expositorClass.goldenText}')
      ..writeln('Verdad central: ${expositorClass.centralTruth}')
      ..writeln();
    for (var index = 0; index < expositorClass.points.length; index++) {
      buffer.writeln('${index + 1}. ${expositorClass.points[index]}');
    }
    return ShareService.compose(body: buffer.toString().trimRight(), heading: 'EXPOSITOR');
  }

  SavedItem _savedItem() => SavedItem(
        type: SavedItemType.expositor,
        id: expositorClass.id,
        title: expositorClass.title,
        subtitle: '${expositorClass.date} · ${expositorClass.classReading}',
        route: '/expositor/${Uri.encodeComponent(expositorClass.id)}',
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

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/expositor'),
        title: const Text('Vivo Manantial'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          ReaderToolbar(
            onIncrease: fontController.increase,
            onDecrease: fontController.decrease,
            actions: [
              StudyClassButton(studyClass: StudyClass.expositor(expositorClass)),
              SaveButton(item: savedItem, saveTooltip: 'Guardar clase'),
              ShareButton(textBuilder: _shareText, subject: expositorClass.title),
            ],
          ),
          const SizedBox(height: 26),
          ReaderTitle(
            eyebrow: 'Expositor',
            title: expositorClass.title,
            subtitle: expositorClass.date,
          ),
          const SizedBox(height: 22),
          // The date is already under the title, so the panel carries only
          // what the title cannot.
          StudyFactsPanel(
            facts: [
              StudyFact(
                icon: Icons.menu_book_outlined,
                label: 'Lectura en clase',
                value: BibleReferenceText(expositorClass.classReading, style: factStyle),
              ),
              StudyFact(
                icon: Icons.auto_awesome_outlined,
                label: 'Texto áureo',
                value: BibleReferenceText(expositorClass.goldenText, style: factStyle),
              ),
              StudyFact(
                icon: Icons.lightbulb_outline,
                label: 'Verdad central',
                value: Text(expositorClass.centralTruth, style: factStyle),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const SectionHeading(title: 'Puntos'),
          const SizedBox(height: 6),
          for (var index = 0; index < expositorClass.points.length; index++)
            StudyPointRow(
              number: index + 1,
              child: BibleReferenceText(expositorClass.points[index], style: pointStyle),
            ),
          const SizedBox(height: 26),
          NotesSection(contentKey: savedItem.key, title: expositorClass.title),
        ],
      ),
    );
  }
}
