import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/missing_content.dart';
import '../../../../shared/widgets/share_button.dart';
import '../../../bible/presentation/widgets/bible_reference_text.dart';
import '../../../favorites/domain/entities/saved_item.dart';
import '../../../favorites/presentation/widgets/save_button.dart';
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

class _ExpositorView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleLarge;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/expositor'),
        title: Text(
          expositorClass.title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          SaveButton(item: _savedItem()),
          ShareButton(textBuilder: _shareText, subject: expositorClass.title),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Fecha: ${expositorClass.date}', style: titleStyle),
            const SizedBox(height: 8),
            BibleReferenceText(
              'Lectura en Clase: ${expositorClass.classReading}',
              style: titleStyle,
            ),
            const SizedBox(height: 8),
            BibleReferenceText(
              'Texto Áureo: ${expositorClass.goldenText}',
              style: titleStyle,
            ),
            const SizedBox(height: 8),
            Text('Verdad Central: ${expositorClass.centralTruth}', style: titleStyle),
            const SizedBox(height: 16),
            Text(
              'Puntos:',
              style: titleStyle?.copyWith(fontWeight: FontWeight.bold),
            ),
            for (var index = 0; index < expositorClass.points.length; index++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Text('${index + 1}.', style: titleStyle),
                title: BibleReferenceText(expositorClass.points[index], style: titleStyle),
              ),
          ],
        ),
      ),
    );
  }
}
