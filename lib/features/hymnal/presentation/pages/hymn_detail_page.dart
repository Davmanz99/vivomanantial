import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/missing_content.dart';
import '../../../../shared/widgets/reader_chrome.dart';
import '../../../../shared/widgets/share_button.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../favorites/domain/entities/saved_item.dart';
import '../../../favorites/presentation/widgets/save_button.dart';
import '../../../service/domain/entities/service_item.dart';
import '../../../service/presentation/widgets/add_to_service_button.dart';
import '../../domain/entities/hymn.dart';
import '../providers/hymn_providers.dart';
import '../widgets/hymn_actions_sheet.dart';
import '../widgets/hymn_picker_sheet.dart';

/// The hymn reader.
///
/// Built to read like the Bible reader rather than like a document viewer:
/// the same navigator pill and step-through arrows, the same toolbar under
/// it, the same serif body text that grows with the shared reading size, and
/// the same tap-a-line-for-actions sheet. Someone who learned to read a psalm
/// here already knows how to read a hymn.
class HymnDetailPage extends ConsumerStatefulWidget {
  const HymnDetailPage({required this.number, super.key});

  final int number;

  @override
  ConsumerState<HymnDetailPage> createState() => _HymnDetailPageState();
}

class _HymnDetailPageState extends ConsumerState<HymnDetailPage> {
  /// Which hymn is on screen. Held here rather than read from the route so
  /// the arrows move through the hymnal without stacking a screen per hymn —
  /// the Bible reader steps through chapters the same way.
  late int _number;

  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _number = widget.number;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _goToHymn(int number) {
    setState(() => _number = number);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _pickHymn(List<Hymn> hymns) async {
    final number = await HymnPickerSheet.show(
      context,
      hymns: hymns,
      currentNumber: _number,
    );
    if (number == null) return;
    _goToHymn(number);
  }

  @override
  Widget build(BuildContext context) {
    return ref.watch(hymnListProvider).when(
          data: (hymns) {
            // Hymn numbers have gaps, so stepping is by position in the list,
            // not by number ± 1.
            final index = hymns.indexWhere((candidate) => candidate.number == _number);

            // A saved or linked hymn number that no longer exists must not
            // take down the screen — `firstWhere` used to throw here.
            if (index < 0) {
              return MissingContent(
                title: 'Himno no disponible',
                message: 'El himno $_number no está en el himnario.',
                fallbackLocation: '/hymnal',
              );
            }

            return _HymnReader(
              hymns: hymns,
              index: index,
              scrollController: _scrollController,
              onGoToHymn: _goToHymn,
              onPickHymn: () => _pickHymn(hymns),
            );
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

class _HymnReader extends ConsumerWidget {
  const _HymnReader({
    required this.hymns,
    required this.index,
    required this.scrollController,
    required this.onGoToHymn,
    required this.onPickHymn,
  });

  final List<Hymn> hymns;
  final int index;
  final ScrollController scrollController;
  final ValueChanged<int> onGoToHymn;
  final VoidCallback onPickHymn;

  Hymn get hymn => hymns[index];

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

  /// The hymn as a point of the order, carrying its stanzas so the pulpit
  /// projects them without reopening the hymnal.
  ServiceItem _serviceItem() => ServiceItem(
        kind: ServiceItemKind.hymn,
        id: '${hymn.number}',
        title: _heading,
        subtitle: '${hymn.verses.length} '
            '${hymn.verses.length == 1 ? 'estrofa' : 'estrofas'}',
        route: '/hymnal/${hymn.number}',
        slides: [for (final stanza in hymn.verses) ServiceBlock(text: stanza)],
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Shared with the Bible reader, so the text size a reader sets once holds
    // across both and survives leaving the screen.
    final fontSize = ref.watch(readerFontSizeProvider);
    final fontController = ref.read(readerFontSizeProvider.notifier);

    final savedItem = _savedItem();

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/hymnal'),
        title: const Text('Vivo Manantial'),
      ),
      body: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          ReaderNavigator(
            label: 'Himno ${hymn.number}',
            icon: Icons.library_music_outlined,
            onTapLabel: onPickHymn,
            onPrevious: index > 0 ? () => onGoToHymn(hymns[index - 1].number) : null,
            onNext: index < hymns.length - 1
                ? () => onGoToHymn(hymns[index + 1].number)
                : null,
            previousTooltip: 'Himno anterior',
            nextTooltip: 'Himno siguiente',
          ),
          const SizedBox(height: 14),
          ReaderToolbar(
            onIncrease: fontController.increase,
            onDecrease: fontController.decrease,
            actions: [
              SaveButton(item: savedItem, saveTooltip: 'Guardar himno'),
              AddToServiceButton(
                item: _serviceItem(),
                addTooltip: 'Añadir himno al culto',
              ),
              ShareButton(textBuilder: _shareText, subject: _heading),
            ],
          ),
          const SizedBox(height: 26),
          ReaderTitle(
            title: hymn.title,
            subtitle: 'Himno ${hymn.number} · ${hymn.verses.length} '
                '${hymn.verses.length == 1 ? 'estrofa' : 'estrofas'}',
          ),
          const SizedBox(height: 22),
          for (final stanza in hymn.verses)
            _Stanza(hymn: hymn, stanza: stanza, savedItem: savedItem, fontSize: fontSize),
        ],
      ),
    );
  }
}

/// One stanza, laid out like a verse in the Bible reader: a tappable block of
/// serif body text that grows with the shared reading size.
class _Stanza extends StatelessWidget {
  const _Stanza({
    required this.hymn,
    required this.stanza,
    required this.savedItem,
    required this.fontSize,
  });

  final Hymn hymn;
  final String stanza;
  final SavedItem savedItem;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(AppTheme.radiusSmall);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: () => HymnActionsSheet.show(
            context,
            hymn: hymn,
            stanza: stanza,
            savedItem: savedItem,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              stanza,
              style: TextStyle(
                fontSize: fontSize,
                height: 1.75,
                fontFamilyFallback: AppTheme.scriptureFontFallback,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
