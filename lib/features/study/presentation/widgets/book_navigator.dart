import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/domain/bible_books.dart';
import '../../domain/study_place.dart';
import '../providers/study_providers.dart';

/// Every book, the open one unfolded into its chapters.
class BookNavigator extends ConsumerStatefulWidget {
  const BookNavigator({this.onOpened, super.key});

  final VoidCallback? onOpened;

  /// The same list in a window, for screens without room to keep it open.
  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 360,
          height: 560,
          child: BookNavigator(onOpened: () => Navigator.pop(context)),
        ),
      ),
    );
  }

  @override
  ConsumerState<BookNavigator> createState() => _BookNavigatorState();
}

class _BookNavigatorState extends ConsumerState<BookNavigator> {
  final _openKey = GlobalKey();
  late String? _unfolded = ref.read(studyPlaceProvider).book;

  @override
  void initState() {
    super.initState();
    _showOpenBook();
  }

  void _showOpenBook() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _openKey.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: 0.1);
    });
  }

  Widget _chapters(String book, StudyPlace at) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (var chapter = 1; chapter <= chapterCountOf(book); chapter++)
            if (book == at.book && chapter == at.chapter case final isOpen)
              Material(
                color: isOpen ? colors.primary : colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    ref.read(studyPlaceProvider.notifier).open(StudyPlace(book, chapter));
                    widget.onOpened?.call();
                  },
                  child: SizedBox(
                    width: 34,
                    height: 32,
                    child: Center(
                      child: Text(
                        '$chapter',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: 13,
                          color: isOpen ? colors.onPrimary : colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final at = ref.watch(studyPlaceProvider);
    ref.listen(studyPlaceProvider, (before, now) {
      if (before?.book == now.book) return;
      // A chapter picked from this very list leaves it where it is.
      final pickedHere = _unfolded == now.book;
      setState(() => _unfolded = now.book);
      if (!pickedHere) _showOpenBook();
    });
    final colors = Theme.of(context).colorScheme;

    Widget heading(Testament testament) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Text(
            testament.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: colors.onSurfaceVariant,
            ),
          ),
        );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final book in bibleBooks) ...[
            if (book == oldTestamentBooks.first) heading(Testament.old),
            if (book == newTestamentBooks.first) heading(Testament.brandNew),
            InkWell(
              key: book == at.book ? _openKey : null,
              onTap: () => setState(() => _unfolded = _unfolded == book ? null : book),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Text(
                  book,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: book == at.book ? FontWeight.w800 : FontWeight.w500,
                    color: book == at.book ? colors.primary : colors.onSurface,
                  ),
                ),
              ),
            ),
            if (_unfolded == book) _chapters(book, at),
          ],
        ],
      ),
    );
  }
}
