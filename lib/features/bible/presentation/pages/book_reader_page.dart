import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/prompt_voice.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/reader_chrome.dart';
import '../../../notes/domain/verse_note.dart';
import '../../../notes/presentation/providers/notes_providers.dart';
import '../../../notes/presentation/widgets/verse_note_card.dart';
import '../../../study/domain/study_place.dart';
import '../../../study/presentation/providers/study_providers.dart';
import '../../domain/bible_books.dart';
import '../../domain/bible_reader_route.dart';
import '../../domain/entities/bible_verse.dart';
import '../../domain/verse_range.dart';
import '../../domain/voice_command.dart';
import '../providers/bible_audio_controller.dart';
import '../providers/bible_providers.dart';
import '../providers/reading_progress_providers.dart';
import '../widgets/chapter_picker_sheet.dart';
import '../widgets/verse_actions_sheet.dart';
import '../widgets/verse_range_sheet.dart';
// Visión baja (desactivado): botón de voz flotante.
// import '../widgets/voice_button.dart';
import '../widgets/voice_command_sheet.dart';
import 'bible_search_page.dart';

/// One row of the reader. Lets it render as a lazy list instead of one giant
/// `RichText`, which is what allows per-verse spacing and tap targets.
sealed class _ReaderItem {
  const _ReaderItem();
}

class _VerseLine extends _ReaderItem {
  const _VerseLine(this.verse, this.index);

  final BibleVerse verse;

  /// Position in the flat verse list, which is also the narrator's cursor —
  /// it is what ties a rendered row to the verse being spoken.
  final int index;
}

class BookReaderPage extends ConsumerStatefulWidget {
  const BookReaderPage({
    required this.bookName,
    this.initialChapter,
    this.initialVerse,
    this.initialToVerse,
    this.autoplay = false,
    super.key,
  });

  final String bookName;

  /// Which chapter to open. Defaults to the first when a caller doesn't say
  /// — the reader always shows exactly one chapter, never a whole book run
  /// together, so there is always a chapter to name, step through and mark.
  final int? initialChapter;

  /// Which verse the link was pointing at, when it named one. The reader
  /// opens scrolled to it and tints it; `null` opens at the top of the
  /// chapter, which is what the book picker and the reading plan want.
  final int? initialVerse;

  /// Last verse of a passage picked by number ("del 1 al 8"): every verse
  /// from [initialVerse] to here is marked, and a big button offers to read
  /// them aloud.
  final int? initialToVerse;

  /// Starts reading the passage aloud as soon as it has loaded.
  final bool autoplay;

  @override
  ConsumerState<BookReaderPage> createState() => _BookReaderPageState();
}

class _BookReaderPageState extends ConsumerState<BookReaderPage> {
  /// Keeps the spoken verse a third of the way down the screen instead of
  /// pinned to the very top, so the next few verses stay readable.
  static const _spokenVerseAlignment = 0.35;

  /// A linked verse lands nearer the top: what follows it is the reason the
  /// citation was worth opening.
  static const _targetVerseAlignment = 0.22;

  late int _chapter;

  /// Identifies the position already handed to [readingPositionProvider], so
  /// rebuilds don't rewrite the same value on every frame.
  String? _recordedKey;

  final _scrollController = ScrollController();

  /// Attached to whichever verse is being spoken, so the list can scroll it
  /// into view without needing to measure every row above it.
  final _spokenVerseKey = GlobalKey();

  /// Attached to the verse a link asked for, for the same reason.
  final _targetVerseKey = GlobalKey();

  /// The verse a link pointed at, tinted so it can be picked out of the
  /// chapter around it. Landing on the right screen is only half the answer
  /// if the reader still has to count rows to find the verse.
  int? _targetVerse;

  /// End of the picked passage, when more than one verse was picked.
  int? _targetToVerse;

  /// True until the scroll to [_targetVerse] has been carried out. It also
  /// makes the list build every row for one frame (see `cacheExtent`), which
  /// is what lets the scroll reach a verse far below the fold.
  bool _targetPending = false;

  /// Keeps the reveal from being queued again by rebuilds that land between
  /// the frame that asked for it and the frame that carries it out.
  bool _revealScheduled = false;

  /// The passage handed to the narrator. Its cursor counts from the start
  /// of the passage, so this is what turns it back into a row of the chapter
  /// and a verse number for the player.
  List<BibleVerse> _passage = const [];
  int _passageOffset = 0;

  @override
  void initState() {
    super.initState();
    _chapter = widget.initialChapter ?? 1;
    _targetVerse = widget.initialVerse;
    _targetToVerse = widget.initialToVerse;
    _targetPending = widget.initialVerse != null;
    _autoplayPending = widget.autoplay;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Remembers where the reader is, but only once the book has actually
  /// loaded — offering to continue in a book that failed to open would send
  /// them straight back to the error.
  void _recordPosition() {
    final key = '${widget.bookName}#$_chapter';
    if (_recordedKey == key) return;
    _recordedKey = key;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(readingPositionProvider.notifier).record(widget.bookName, _chapter);
    });
  }

  void _goToChapter(int chapter) {
    // The narrator's cursor points into the chapter being left behind.
    ref.read(bibleAudioControllerProvider.notifier).stop();
    setState(() {
      _chapter = chapter;
      // The linked verse belonged to the chapter being left.
      _targetVerse = null;
      _targetToVerse = null;
      _targetPending = false;
    });

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _pickChapter() async {
    final place = await ChapterPickerSheet.show(
      context,
      book: widget.bookName,
      currentChapter: _chapter,
    );
    if (place == null || !mounted) return;
    _goToChapter(place.chapter);

    final verse = place.verse;
    if (verse != null) {
      // Same path a citation link takes: tint the verse and jump to it.
      setState(() {
        _targetVerse = verse;
        _targetToVerse = place.toVerse;
        _targetPending = true;
        _revealScheduled = false;
      });
    }
  }

  void _toggleRead(int chapter) {
    final nowRead = ref.read(readChaptersProvider.notifier).toggle(widget.bookName, chapter);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          nowRead
              ? '${widget.bookName} $chapter marcado como leído'
              : 'Marca quitada de ${widget.bookName} $chapter',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _scrollToSpokenVerse() {
    // After the frame, so the key is attached to the row that was just built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _spokenVerseKey.currentContext;
      // Null when the verse is far outside the viewport — nothing sensible
      // to scroll to, and the next verses will bring it back into range.
      if (context == null || !context.mounted) return;

      Scrollable.ensureVisible(
        context,
        alignment: _spokenVerseAlignment,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    });
  }

  /// Brings the verse a link asked for onto the screen, once.
  ///
  /// Runs after the frame that carried the oversized `cacheExtent`, so the
  /// row exists even when it sits thousands of pixels below the fold — a
  /// lazy list has nothing to scroll to otherwise, which is why these links
  /// used to stop at the top of the chapter.
  ///
  /// The scroll is a jump rather than an animation: animating past a hundred
  /// verses of Salmos to land on one is a blur, not an orientation.
  void _revealTargetVerse() {
    if (!_targetPending || _revealScheduled) return;
    _revealScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final context = _targetVerseKey.currentContext;
      // Null when the citation named a verse the chapter doesn't have. The
      // chapter is still the right place to be, so it just opens at the top.
      if (context != null && context.mounted) {
        Scrollable.ensureVisible(context, alignment: _targetVerseAlignment);
      }

      // Drops the cacheExtent back to normal now that the jump is done.
      setState(() => _targetPending = false);
    });
  }

  /// Reads [range] of the chapter's [verses] aloud, announcing it first and
  /// closing with "Fin de la lectura".
  /// Set by a spoken request: read the marked passage (or the chapter) as
  /// soon as the chapter it belongs to is on screen.
  bool _autoplayPending = false;

  /// Plays what a spoken request asked for, once the chapter has loaded.
  void _runAutoplay(List<BibleVerse> verses) {
    if (!_autoplayPending) return;
    _autoplayPending = false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || verses.isEmpty) return;
      final first = _targetVerse ?? verses.first.number;
      if (!verses.any((verse) => verse.number == first)) {
        _sayProblem(
          '${widget.bookName} $_chapter tiene ${verses.last.number} versículos. '
          'No hay versículo $first.',
        );
        return;
      }
      final last = (_targetToVerse ?? verses.last.number).clamp(first, verses.last.number);
      _playRange(verses, (from: first, to: last));
    });
  }

  /// Says what went wrong out loud and on screen, so it reaches him whether
  /// or not he is looking.
  void _sayProblem(String message) {
    ref.read(promptVoiceProvider).say(message);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// "Pedir por voz": listens for a request and goes there, reading.
  Future<void> _listenForRequest() async {
    await ref.read(bibleAudioControllerProvider.notifier).stop();
    if (!mounted) return;
    final command = await VoiceCommandSheet.show(context);
    if (command == null || !mounted) return;
    _goToRequest(command);
  }

  void _goToRequest(VoiceCommand command) {
    final book = command.book ?? widget.bookName;
    final otherBook = book != widget.bookName;
    final chapter = command.chapter ?? (otherBook ? 1 : _chapter);

    final chapters = chapterCountOf(book);
    if (chapters > 0 && (chapter < 1 || chapter > chapters)) {
      _sayProblem('$book tiene $chapters capítulos. No hay capítulo $chapter.');
      return;
    }

    if (otherBook) {
      context.pushReplacement(bibleReaderRoute(
        book: book,
        chapter: chapter,
        verse: command.fromVerse,
        toVerse: command.toVerse,
        play: true,
      ));
      return;
    }

    if (chapter != _chapter) _goToChapter(chapter);
    setState(() {
      _targetVerse = command.fromVerse;
      _targetToVerse = command.toVerse;
      _targetPending = command.fromVerse != null;
      _revealScheduled = false;
      _autoplayPending = true;
    });
  }

  void _playRange(List<BibleVerse> verses, VerseRange range) {
    final start = verses.indexWhere((verse) => verse.number >= range.from);
    final end = verses.lastIndexWhere((verse) => verse.number <= range.to);
    if (start < 0 || end < start) return;
    final passage = verses.sublist(start, end + 1);

    setState(() {
      _passage = passage;
      _passageOffset = start;
    });
    ref.read(bibleAudioControllerProvider.notifier).play(
          passage,
          fromIndex: 0,
          intro: announceRange(
            widget.bookName,
            _chapter,
            range,
            first: verses.first.number,
            last: verses.last.number,
          ),
          outro: endOfReadingAnnouncement,
        );
  }

  Future<void> _chooseAndPlay(List<BibleVerse> verses, {int? from}) async {
    if (verses.isEmpty) return;
    final range = await VerseRangeSheet.show(
      context,
      book: widget.bookName,
      chapter: _chapter,
      verseNumbers: [for (final verse in verses) verse.number],
      from: from,
    );
    if (range != null && mounted) _playRange(verses, range);
  }

  bool _isInPassage(int number) {
    final first = _targetVerse;
    if (first == null) return false;
    return number >= first && number <= (_targetToVerse ?? first);
  }

  List<_ReaderItem> _buildItems(List<BibleVerse> verses) {
    return [
      for (var index = 0; index < verses.length; index++) _VerseLine(verses[index], index),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final book = ref.watch(bibleBookProvider(widget.bookName));
    final audio = ref.watch(bibleAudioControllerProvider);
    final fontSize = ref.watch(readerFontSizeProvider);

    ref.listen(
      bibleAudioControllerProvider.select((state) => state.currentIndex),
      (_, __) => _scrollToSpokenVerse(),
    );

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/bible'),
        title: const Text('Vivo Manantial'),
        actions: [
          if (ref.watch(studyAvailableProvider))
            IconButton(
              icon: const Icon(Icons.history_edu_outlined),
              tooltip: 'Estudiar este capítulo',
              onPressed: () {
                ref.read(studyPlaceProvider.notifier).open(StudyPlace(widget.bookName, _chapter));
                ref.read(studyTextVisibleProvider.notifier).state = true;
                context.go('/bible');
              },
            ),
          IconButton(
            icon: const Icon(Icons.manage_search),
            tooltip: 'Buscar en el texto',
            // Reachable from the page where a half-remembered verse usually
            // comes to mind: the one being read.
            onPressed: () => context.push(BibleSearchPage.route),
          ),
          IconButton(
            icon: const Icon(Icons.mic_rounded),
            tooltip: 'Pedir por voz',
            onPressed: _listenForRequest,
          ),
        ],
      ),
      body: AsyncValueView(
        value: book,
        data: (context, allVerses) {
          _recordPosition();

          // Slicing here rather than reloading per chapter is what makes the
          // prev/next buttons feel instant.
          final chapterCount = chapterCountOf(widget.bookName) > 0
              ? chapterCountOf(widget.bookName)
              : (allVerses.isEmpty ? 0 : allVerses.last.chapter);
          final verses = allVerses.where((verse) => verse.chapter == _chapter).toList();
          final items = _buildItems(verses);

          _revealTargetVerse();
          _runAutoplay(verses);

          // One leading slot for the chapter pill, toolbar and title, and one
          // trailing slot for the end-of-chapter prompt.
          final rowCount = items.length + 2;

          Widget buildRow(BuildContext context, int index) {
            if (index == 0) {
              return _buildHeader(verses, chapterCount, audio);
            }

            if (index == items.length + 1) {
              return _ChapterEndCard(
                book: widget.bookName,
                chapter: _chapter,
                hasNext: _chapter < chapterCount,
                onMarkRead: () => _toggleRead(_chapter),
                onNext: () => _goToChapter(_chapter + 1),
              );
            }

            final item = items[index - 1];
            return switch (item) {
              _VerseLine(:final verse, index: final verseIndex) =>
                _buildVerse(verses, verse, verseIndex, audio, fontSize),
            };
          }

          return ListView.builder(
            controller: _scrollController,
            // Visión baja (desactivado): con el botón de voz flotante el pie
            // necesitaba 170 para no tapar el final del capítulo.
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            // For the one frame before the jump to a linked verse, lay out
            // the whole chapter instead of the visible slice: a row a lazy
            // list hasn't built yet has no position to scroll to, which is
            // why these links stopped at the top of the chapter. A chapter is
            // at most 176 verses, so it costs that one frame and nothing
            // after it.
            //
            // `scrollCacheExtent` replaces this, but only on Flutter 3.41 and
            // newer; the deprecated form still works there and also on the
            // older SDKs this project builds with.
            // ignore: deprecated_member_use
            cacheExtent: _targetPending ? 100000 : null,
            itemCount: rowCount,
            itemBuilder: buildRow,
          );
        },
      ),
      // Visión baja (desactivado): botón de voz amarillo gigante flotante.
      // Ahora el micrófono está en la barra superior, a la derecha.
      // floatingActionButton: VoiceButton(onPressed: _listenForRequest),
      bottomNavigationBar: audio.isActive
          ? _NarrationBar(
              label: _passage.isEmpty
                  ? null
                  : 'Versículo ${_passage[audio.currentIndex.clamp(0, _passage.length - 1)].number}'
                      ' · hasta el ${_passage.last.number}',
            )
          : _passageBar(book.valueOrNull),
    );
  }

  /// "Escuchar versículos 1 al 8", docked at the foot of the screen while a
  /// picked passage is marked — the one step between choosing the verses and
  /// hearing them.
  Widget? _passageBar(List<BibleVerse>? allVerses) {
    final first = _targetVerse;
    if (first == null || allVerses == null) return null;
    final verses = allVerses.where((verse) => verse.chapter == _chapter).toList();
    // A stale link to a verse the chapter doesn't have has nothing to read.
    if (!verses.any((verse) => verse.number == first)) return null;
    final last = (_targetToVerse ?? verses.last.number).clamp(first, verses.last.number);
    final label = last == first ? 'Escuchar el versículo $first' : 'Escuchar del $first al $last';

    return Material(
      color: AppTheme.panelBackground(Theme.of(context).colorScheme),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _playRange(verses, (from: first, to: last)),
                  icon: const Icon(Icons.headphones_rounded),
                  label: Text(label),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Quitar la selección',
                onPressed: () => setState(() {
                  _targetVerse = null;
                  _targetToVerse = null;
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(List<BibleVerse> verses, int chapterCount, BibleAudioState audio) {
    final colorScheme = Theme.of(context).colorScheme;
    final chapter = _chapter;

    final isRead = ref.watch(readChaptersProvider).contains(
          readChapterKey(widget.bookName, chapter),
        );

    return Column(
      children: [
        ReaderNavigator(
          label: '${widget.bookName} $chapter',
          icon: Icons.menu_book_outlined,
          onTapLabel: _pickChapter,
          onPrevious: chapter > 1 ? () => _goToChapter(chapter - 1) : null,
          onNext: chapter < chapterCount ? () => _goToChapter(chapter + 1) : null,
          previousTooltip: 'Capítulo anterior',
          nextTooltip: 'Capítulo siguiente',
        ),
        const SizedBox(height: 14),
        ReaderToolbar(
          onIncrease: ref.read(readerFontSizeProvider.notifier).increase,
          onDecrease: ref.read(readerFontSizeProvider.notifier).decrease,
          actions: [
            IconButton(
              icon: Icon(
                isRead ? Icons.check_circle : Icons.check_circle_outline,
                size: 21,
                color: isRead ? colorScheme.primary : null,
              ),
              tooltip: isRead ? 'Quitar marca de leído' : 'Marcar capítulo como leído',
              onPressed: () => _toggleRead(chapter),
            ),
            TextButton.icon(
              onPressed: () {
                final controller = ref.read(bibleAudioControllerProvider.notifier);
                if (audio.isActive) {
                  controller.stop();
                } else {
                  _chooseAndPlay(verses);
                }
              },
              icon: Icon(
                audio.isActive ? Icons.stop_rounded : Icons.headphones_rounded,
                size: 19,
              ),
              label: Text(audio.isActive ? 'Detener' : 'Escuchar'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        ReaderTitle(
          title: '${widget.bookName} $chapter',
          subtitle: '${verses.length} versículos · $chapterCount capítulos en el libro',
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  Widget _buildVerse(
    List<BibleVerse> verses,
    BibleVerse verse,
    int verseIndex,
    BibleAudioState audio,
    double fontSize,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSpoken = audio.isActive && audio.currentIndex + _passageOffset == verseIndex;
    final isTarget = _isInPassage(verse.number);
    final borderRadius = BorderRadius.circular(AppTheme.radiusSmall);
    final noteKey =
        verseNoteKey((book: verse.book, chapter: verse.chapter, verse: verse.number));
    final hasNote = ref.watch(noteProvider(noteKey)) != null;

    return Padding(
      // A verse can be both the narrator's and the link's; the narrator wins
      // the key, since it moves and the link's mark does not. Only the first
      // verse of a passage carries it: that is where the jump lands.
      key: isSpoken
          ? _spokenVerseKey
          : verse.number == _targetVerse
              ? _targetVerseKey
              : null,
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: isSpoken || isTarget
            ? colorScheme.primary.withValues(alpha: isTarget ? 0.13 : 0.1)
            : Colors.transparent,
        // The outline is what separates "this is the verse you followed a
        // link to" from the softer tint the narrator leaves behind.
        shape: isTarget
            ? RoundedRectangleBorder(
                borderRadius: borderRadius,
                side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.5)),
              )
            : null,
        borderRadius: isTarget ? null : borderRadius,
        child: InkWell(
          borderRadius: borderRadius,
          // Tapping opens the verse's actions rather than starting narration
          // directly. Long-press would keep the old one-tap "read from here",
          // but it hides saving, copying and sharing behind a gesture many
          // readers never try — and narration stays one tap away inside the
          // sheet, plus the toolbar's "Escuchar" for the whole chapter.
          onTap: () => VerseActionsSheet.show(
            context,
            verse: verse,
            onListen: () => _playRange(verses, (from: verse.number, to: verses.last.number)),
            onListenUntil: () => _chooseAndPlay(verses, from: verse.number),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: RichText(
              // RichText ignores the reader's text size unless handed it —
              // without this the verses never grew with "Tamaño de letra" or
              // "Ampliar toda la app".
              textScaler: MediaQuery.textScalerOf(context),
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '${verse.number} ',
                    style: TextStyle(
                      fontSize: fontSize * 0.72,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  ),
                  TextSpan(
                    text: verse.text,
                    style: TextStyle(
                      fontSize: fontSize,
                      height: 1.75,
                      fontFamilyFallback: AppTheme.scriptureFontFallback,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (hasNote) verseNoteMark(colorScheme.primary, fontSize),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The prompt that closes every chapter: "did you finish this?", the button
/// that marks it, and the way on to the next one.
///
/// Sits inline at the end of the text rather than popping up as a dialog.
/// Reaching it *is* finishing the chapter, so it appears exactly when it is
/// relevant — and someone reading five chapters in a row gets five quiet
/// cards instead of five interruptions. It follows how the category works:
/// YouVersion marks readings with an explicit "mark as completed" control
/// and only shows a dialog *after* a day is done, as a celebration.
class _ChapterEndCard extends ConsumerWidget {
  const _ChapterEndCard({
    required this.book,
    required this.chapter,
    required this.hasNext,
    required this.onMarkRead,
    required this.onNext,
  });

  final String book;
  final int chapter;
  final bool hasNext;
  final VoidCallback onMarkRead;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final isRead = ref.watch(readChaptersProvider).contains(readChapterKey(book, chapter));

    return Container(
      margin: const EdgeInsets.only(top: 28),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(colorScheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
          color: isRead
              ? colorScheme.primary.withValues(alpha: 0.4)
              : colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isRead ? Icons.check_circle : Icons.menu_book_outlined,
                size: 20,
                color: isRead ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isRead ? 'Leíste $book $chapter' : '¿Terminaste de leer $book $chapter?',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isRead)
            OutlinedButton.icon(
              onPressed: onMarkRead,
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: const Text('Quitar marca'),
            )
          else
            FilledButton.icon(
              onPressed: onMarkRead,
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text('Marcar como leído'),
            ),
          if (hasNext) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onNext,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text('Continuar en $book ${chapter + 1}'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Playback controls docked at the bottom while a chapter is being read
/// aloud, so they stay reachable no matter how far the reader has scrolled.
class _NarrationBar extends ConsumerWidget {
  const _NarrationBar({this.label});

  /// Which verse is being read, by its number in the chapter.
  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final audio = ref.watch(bibleAudioControllerProvider);
    final controller = ref.read(bibleAudioControllerProvider.notifier);

    return Material(
      color: AppTheme.panelBackground(colorScheme),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: audio.total == 0 ? 0 : (audio.currentIndex + 1) / audio.total,
              minHeight: 3,
              backgroundColor: colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.skip_previous_rounded),
                    tooltip: 'Versículo anterior',
                    onPressed: () => controller.skip(-1),
                  ),
                  IconButton.filled(
                    icon: Icon(
                      audio.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    tooltip: audio.isPlaying ? 'Pausar' : 'Reanudar',
                    onPressed: () => audio.isPlaying ? controller.pause() : controller.resume(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next_rounded),
                    tooltip: 'Siguiente versículo',
                    onPressed: () => controller.skip(1),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      label ?? 'Versículo ${audio.currentIndex + 1} de ${audio.total}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  _SpeedButton(
                    speed: audio.speed,
                    onChanged: controller.setSpeed,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Cerrar reproductor',
                    onPressed: controller.stop,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeedButton extends StatelessWidget {
  const _SpeedButton({required this.speed, required this.onChanged});

  final BibleAudioSpeed speed;
  final ValueChanged<BibleAudioSpeed> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<BibleAudioSpeed>(
      tooltip: 'Velocidad de lectura',
      initialValue: speed,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final option in BibleAudioSpeed.values)
          PopupMenuItem(value: option, child: Text(option.label)),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Text(
          speed.label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
