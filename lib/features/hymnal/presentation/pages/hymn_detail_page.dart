import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/font_size_controls.dart';
import '../../../../shared/widgets/missing_content.dart';
import '../../../../shared/widgets/share_button.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../favorites/domain/entities/saved_item.dart';
import '../../../favorites/presentation/widgets/save_button.dart';
import '../../domain/entities/hymn.dart';
import '../providers/hymn_providers.dart';

class HymnDetailPage extends ConsumerWidget {
  const HymnDetailPage({required this.number, super.key});

  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(hymnListProvider).when(
          data: (hymns) {
            // A saved or linked hymn number that no longer exists must not
            // take down the screen — `firstWhere` used to throw here.
            Hymn? hymn;
            for (final candidate in hymns) {
              if (candidate.number == number) {
                hymn = candidate;
                break;
              }
            }

            if (hymn == null) {
              return MissingContent(
                title: 'Himno no disponible',
                message: 'El himno $number no está en el himnario.',
                fallbackLocation: '/hymnal',
              );
            }

            return _HymnScaffold(hymn: hymn);
          },
          loading: () => const LoadingScaffold(fallbackLocation: '/hymnal'),
          error: (error, _) => MissingContent(
            title: 'No se pudo cargar el himno',
            message: '$error',
            fallbackLocation: '/hymnal',
          ),
        );
  }
}

class _HymnScaffold extends ConsumerWidget {
  const _HymnScaffold({required this.hymn});

  final Hymn hymn;

  String get _heading => 'Himno ${hymn.number} · ${hymn.title}';

  String _shareText() => ShareService.compose(
        body: hymn.verses.join('\n\n'),
        heading: _heading,
      );

  SavedItem _savedItem() => SavedItem(
        type: SavedItemType.hymn,
        id: '${hymn.number}',
        title: _heading,
        route: '/hymnal/${hymn.number}',
        savedAt: DateTime.now(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Shared with the Bible reader, so the text size a reader sets once
    // holds across both and survives leaving the screen.
    final fontSize = ref.watch(readerFontSizeProvider);
    final controller = ref.read(readerFontSizeProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/hymnal'),
        title: const Text('Detalle del Himno'),
        actions: [
          SaveButton(item: _savedItem()),
          ShareButton(textBuilder: _shareText, subject: _heading),
          FontSizeControls(
            onIncrease: controller.increase,
            onDecrease: controller.decrease,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Himno ${hymn.number} - ${hymn.title}',
              style: TextStyle(fontSize: fontSize + 4, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            for (final verse in hymn.verses)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(verse, style: TextStyle(fontSize: fontSize)),
              ),
          ],
        ),
      ),
    );
  }
}
