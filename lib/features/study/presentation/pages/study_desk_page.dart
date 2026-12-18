import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../bible/domain/bible_reader_route.dart';
import '../../../bible/presentation/pages/bible_search_page.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/study_place.dart';
import '../providers/study_providers.dart';
import '../widgets/book_navigator.dart';
import '../widgets/study_bible_text.dart';
import '../widgets/study_sources.dart';
import '../widgets/study_tools_panel.dart';

/// Where the classic list of books lives on the web, whose Bible tab opens
/// the study desk instead.
const bibleLibraryRoute = '/bible/libros';

/// The Bible for study, as the web opens it: the books, the text and the
/// tools side by side, all on the same verse.
class StudyDeskPage extends ConsumerWidget {
  const StudyDeskPage({super.key});

  /// Wide enough for the text and a tool together.
  static const _twoPanes = 760.0;

  /// Wide enough to keep the list of books open as well.
  static const _threePanes = 1100.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Column(
              children: [
                _DeskBar(
                  compact: width < _twoPanes,
                  showBooksButton: width < _threePanes,
                ),
                const Divider(height: 1),
                Expanded(
                  child: width < _twoPanes
                      ? const _SinglePane()
                      : Row(
                          children: [
                            if (width >= _threePanes) ...[
                              const SizedBox(width: 210, child: BookNavigator()),
                              const VerticalDivider(width: 1),
                            ],
                            const Expanded(child: _SplitPanes()),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SinglePane extends ConsumerWidget {
  const _SinglePane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        const StudyToolBar(withText: true),
        const Divider(height: 1),
        Expanded(
          child: ref.watch(studyTextVisibleProvider)
              ? const StudyBibleText()
              : const StudyToolView(),
        ),
      ],
    );
  }
}

/// The text and the tools, with a divider the reader can drag.
class _SplitPanes extends StatefulWidget {
  const _SplitPanes();

  @override
  State<_SplitPanes> createState() => _SplitPanesState();
}

class _SplitPanesState extends State<_SplitPanes> {
  double _share = 0.5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const handle = 12.0;
        final room = constraints.maxWidth - handle;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: room * _share, child: const StudyBibleText()),
            MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (drag) => setState(
                  () => _share = (_share + drag.delta.dx / room).clamp(0.3, 0.7),
                ),
                child: const SizedBox(
                  width: handle,
                  child: Center(child: VerticalDivider(width: 1)),
                ),
              ),
            ),
            SizedBox(
              width: room * (1 - _share),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StudyToolBar(),
                  Divider(height: 1),
                  Expanded(child: StudyToolView()),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Where the desk is, and the ways to somewhere else.
class _DeskBar extends ConsumerStatefulWidget {
  const _DeskBar({required this.compact, required this.showBooksButton});

  final bool compact;
  final bool showBooksButton;

  @override
  ConsumerState<_DeskBar> createState() => _DeskBarState();
}

class _DeskBarState extends ConsumerState<_DeskBar> {
  final _goTo = TextEditingController();

  @override
  void dispose() {
    _goTo.dispose();
    super.dispose();
  }

  /// A reference goes there; anything else is searched for in the text.
  void _submit(String typed) {
    if (typed.trim().isEmpty) return;
    final place = parseTypedReference(typed);
    if (place == null) {
      context.push(BibleSearchPage.routeFor(typed.trim()));
      return;
    }
    _goTo.clear();
    ref.read(studyPlaceProvider.notifier).open(place);
    ref.read(studyTextVisibleProvider.notifier).state = true;
  }

  @override
  Widget build(BuildContext context) {
    final place = ref.watch(studyPlaceProvider);
    final places = ref.read(studyPlaceProvider.notifier);
    final fontSize = ref.read(readerFontSizeProvider.notifier);

    final title = widget.showBooksButton
        ? TextButton.icon(
            icon: const Icon(Icons.menu_book, size: 20),
            label: Text(place.chapterLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
            onPressed: () => BookNavigator.show(context),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              place.chapterLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          );

    final search = TextField(
      controller: _goTo,
      onSubmitted: _submit,
      textInputAction: TextInputAction.go,
      decoration: const InputDecoration(
        isDense: true,
        prefixIcon: Icon(Icons.search, size: 20),
        hintText: 'Juan 3:16, o una palabra',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );

    final navigation = [
      IconButton(
        icon: const Icon(Icons.undo),
        tooltip: 'Volver al pasaje anterior',
        onPressed: places.canGoBack ? places.back : null,
      ),
      IconButton(
        icon: const Icon(Icons.chevron_left),
        tooltip: 'Capítulo anterior',
        onPressed: place.isFirst ? null : () => places.open(place.previousChapter),
      ),
      Flexible(child: title),
      IconButton(
        icon: const Icon(Icons.chevron_right),
        tooltip: 'Capítulo siguiente',
        onPressed: place.isLast ? null : () => places.open(place.nextChapter),
      ),
    ];

    final menu = PopupMenuButton<VoidCallback>(
      tooltip: 'Más opciones',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(value: fontSize.increase, child: const Text('Letra más grande')),
        PopupMenuItem(value: fontSize.decrease, child: const Text('Letra más pequeña')),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: () => context.push(bibleReaderRoute(
            book: place.book,
            chapter: place.chapter,
            verse: place.verse,
          )),
          child: const Text('Solo leer o escuchar'),
        ),
        PopupMenuItem(
          value: () => context.push(bibleLibraryRoute),
          child: const Text('Plan de lectura'),
        ),
        PopupMenuItem(
          value: () => showStudySources(context),
          child: const Text('Fuentes'),
        ),
      ],
    );

    if (widget.compact) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [...navigation, menu],
            ),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: search),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          Expanded(child: Row(children: navigation)),
          SizedBox(width: 280, child: search),
          menu,
        ],
      ),
    );
  }
}

/// What the Bible tab shows: the desk where this build carries it, and
/// [library], the list of books, everywhere else.
class BibleTab extends ConsumerWidget {
  const BibleTab({required this.library, super.key});

  final Widget library;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(studyAvailableProvider) ? const StudyDeskPage() : library;
}
