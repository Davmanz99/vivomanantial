import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../bible/domain/bible_books.dart';
import '../../../bible/domain/entities/bible_verse.dart';
import '../../../bible/domain/verse_range.dart';
import '../../../bible/presentation/providers/bible_audio_controller.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../theme/accessible_style.dart';
import '../widgets/big_message.dart';
import '../widgets/big_widgets.dart';
import 'big_verse_picker_pages.dart';

String bigChaptersRoute(String book) => '/libro/${Uri.encodeComponent(book)}';

String bigReaderRoute(String book, int chapter, {int? verse}) =>
    '/libro/${Uri.encodeComponent(book)}/$chapter${verse == null ? '' : '?verse=$verse'}';

/// Two buttons, one per testament, so nobody has to scroll past 39 books to
/// reach Mateo.
class BigTestamentsPage extends StatelessWidget {
  const BigTestamentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);

    return BigPage(
      title: 'Biblia',
      body: ListView(
        padding: EdgeInsets.all(style.gutter),
        children: [
          BigButton(
            label: Testament.old.label,
            subtitle: 'De Génesis a Malaquías',
            onPressed: () => context.push('/biblia/antiguo'),
          ),
          SizedBox(height: style.gap * 1.5),
          BigButton(
            label: Testament.brandNew.label,
            subtitle: 'De Mateo a Apocalipsis',
            onPressed: () => context.push('/biblia/nuevo'),
          ),
        ],
      ),
    );
  }
}

class BigBooksPage extends StatelessWidget {
  const BigBooksPage({super.key, required this.testament});

  final Testament testament;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);
    final books = testament == Testament.old ? oldTestamentBooks : newTestamentBooks;

    return BigPage(
      title: testament.label,
      body: BigGrid(
        // Wide enough for "1 Tesalonicenses" on one line on a tablet on its
        // side; anything narrower wraps rather than shrinking.
        minTileWidth: style.label * 9,
        itemCount: books.length,
        itemBuilder: (context, index) => BigButton(
          label: books[index],
          onPressed: () => context.push(bigChaptersRoute(books[index])),
        ),
      ),
    );
  }
}

class BigChaptersPage extends StatelessWidget {
  const BigChaptersPage({super.key, required this.book});

  final String book;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);
    final count = chapterCountOf(book);

    if (count == 0) {
      return BigPage(title: 'Biblia', body: BigMessage(text: 'No encontramos el libro «$book».'));
    }

    return BigPage(
      title: '$book\nElige el capítulo',
      body: BigGrid(
        minTileWidth: style.buttonHeight * 1.3,
        itemCount: count,
        itemBuilder: (context, index) => BigButton(
          label: '${index + 1}',
          center: true,
          onPressed: () => context.push(bigReaderRoute(book, index + 1)),
        ),
      ),
    );
  }
}

/// One chapter in very large type, with "Anterior" and "Siguiente" always
/// at the foot of the screen — or, while it is being read aloud, "Pausar"
/// and "Detener".
///
/// Above the text, the two ways to listen: the whole chapter, or a passage
/// picked by number ("desde el 1 hasta el 8"). Tapping any verse jumps
/// straight to "¿hasta cuál?" starting from it.
class BigReaderPage extends ConsumerStatefulWidget {
  const BigReaderPage({super.key, required this.book, required this.chapter, this.verse});

  final String book;
  final int chapter;

  /// Highlighted and scrolled to when the link pointed at one verse — the
  /// verse of the day opening its chapter.
  final int? verse;

  @override
  ConsumerState<BigReaderPage> createState() => _BigReaderPageState();
}

class _BigReaderPageState extends ConsumerState<BigReaderPage> {
  final _verseKeys = <int, GlobalKey>{};
  bool _scrolledToTarget = false;

  /// The passage handed to the narrator, to turn its cursor back into a
  /// verse number.
  List<BibleVerse> _passage = const [];

  /// Last verse of a passage that stops before the end of the chapter, so
  /// that once it has been read we can offer to carry on after it.
  int? _passageEnd;

  /// Set once such a passage has been read to the end.
  int? _continueFrom;

  GlobalKey _keyFor(int number) => _verseKeys.putIfAbsent(number, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    // After the frame: providers can't be written to during the build that
    // first reads them.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(readingPositionProvider.notifier).record(widget.book, widget.chapter);
    });
  }

  void _scrollTo(int number) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _verseKeys[number]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.2,
          duration: const Duration(milliseconds: 300),
        );
      }
    });
  }

  void _play(List<BibleVerse> chapterVerses, VerseRange range) {
    final passage = chapterVerses
        .where((verse) => verse.number >= range.from && verse.number <= range.to)
        .toList();
    if (passage.isEmpty) return;
    final first = chapterVerses.first.number;
    final last = chapterVerses.last.number;

    setState(() {
      _passage = passage;
      _passageEnd = range.to < last ? range.to : null;
      _continueFrom = null;
    });
    ref.read(bibleAudioControllerProvider.notifier).play(
          passage,
          fromIndex: 0,
          intro: announceRange(widget.book, widget.chapter, range, first: first, last: last),
          outro: endOfReadingAnnouncement,
        );
  }

  Future<void> _pickAndPlay(String route, List<BibleVerse> chapterVerses) async {
    final range = await context.push<VerseRange>(route);
    if (range != null && mounted) _play(chapterVerses, range);
  }

  void _stop() {
    // Cleared first: stopping by hand is not "the passage ended".
    setState(() => _passageEnd = null);
    ref.read(bibleAudioControllerProvider.notifier).stop();
  }

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);
    final book = widget.book;
    final chapter = widget.chapter;
    final previous = _neighbour(book, chapter, -1);
    final next = _neighbour(book, chapter, 1);

    final audio = ref.watch(bibleAudioControllerProvider);
    final controller = ref.read(bibleAudioControllerProvider.notifier);
    final spoken = audio.isActive && _passage.isNotEmpty
        ? _passage[audio.currentIndex.clamp(0, _passage.length - 1)].number
        : null;

    ref.listen(bibleAudioControllerProvider, (before, now) {
      if (now.isActive &&
          _passage.isNotEmpty &&
          (before?.currentIndex != now.currentIndex || before?.isActive != true)) {
        _scrollTo(_passage[now.currentIndex.clamp(0, _passage.length - 1)].number);
      }
      final finished = before?.isPlaying == true && now.status == BibleAudioStatus.idle;
      if (finished && _passageEnd != null) {
        setState(() {
          _continueFrom = _passageEnd! + 1;
          _passageEnd = null;
        });
      }
    });

    return BigPage(
      title: '$book $chapter',
      body: ref.watch(bibleBookProvider(book)).when(
            loading: () => const BigMessage(text: 'Cargando…'),
            error: (_, __) => const BigMessage(text: 'No se pudo abrir este capítulo.'),
            data: (verses) {
              final inChapter = verses.where((verse) => verse.chapter == chapter).toList();
              if (inChapter.isEmpty) {
                return const BigMessage(text: 'Este capítulo no existe.');
              }
              if (widget.verse != null && !_scrolledToTarget) {
                _scrolledToTarget = true;
                _scrollTo(widget.verse!);
              }
              final first = inChapter.first.number;
              final last = inChapter.last.number;
              final continueFrom = _continueFrom;

              return Scrollbar(
                // Not a lazy list: the verse to jump to has to exist before
                // it can be scrolled to, and even Salmos 119 is cheap to lay
                // out whole.
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    style.gutter,
                    style.gutter,
                    style.gutter * 1.8,
                    style.gutter * 3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (continueFrom != null && continueFrom <= last) ...[
                        BigButton(
                          label: 'Seguir desde el versículo $continueFrom',
                          icon: Icons.play_arrow_rounded,
                          onPressed: () => _play(inChapter, (from: continueFrom, to: last)),
                        ),
                        SizedBox(height: style.gap),
                      ],
                      BigButton(
                        label: 'Escuchar el capítulo',
                        icon: Icons.volume_up_rounded,
                        onPressed: () => _play(inChapter, (from: first, to: last)),
                      ),
                      SizedBox(height: style.gap),
                      BigButton(
                        label: 'Elegir versículos',
                        subtitle: 'Desde cuál y hasta cuál',
                        icon: Icons.format_list_numbered_rounded,
                        outlined: true,
                        onPressed: () => _pickAndPlay(bigFromVerseRoute(book, chapter), inChapter),
                      ),
                      SizedBox(height: style.gap),
                      Text(
                        'O toca un versículo para escucharlo desde ahí.',
                        style: TextStyle(
                          fontSize: style.small,
                          fontWeight: FontWeight.w600,
                          color: style.text,
                        ),
                      ),
                      SizedBox(height: style.gap * 1.5),
                      for (final verse in inChapter)
                        _VerseBlock(
                          key: _keyFor(verse.number),
                          verse: verse,
                          highlighted: spoken == null
                              ? verse.number == widget.verse
                              : verse.number == spoken,
                          onTap: () => _pickAndPlay(
                            bigToVerseRoute(book, chapter, verse.number),
                            inChapter,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
      bottom: audio.isActive
          ? Row(
              children: [
                Expanded(
                  child: BigButton(
                    label: audio.isPlaying ? 'Pausar' : 'Continuar',
                    icon: audio.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    center: true,
                    singleLine: true,
                    onPressed: audio.isPlaying ? controller.pause : controller.resume,
                  ),
                ),
                SizedBox(width: style.gap),
                Expanded(
                  child: BigButton(
                    label: 'Detener',
                    icon: Icons.stop_rounded,
                    center: true,
                    outlined: true,
                    singleLine: true,
                    onPressed: _stop,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: BigButton(
                    label: 'Anterior',
                    center: true,
                    outlined: true,
                    singleLine: true,
                    onPressed: previous == null
                        ? null
                        : () => context
                            .pushReplacement(bigReaderRoute(previous.book, previous.chapter)),
                  ),
                ),
                SizedBox(width: style.gap),
                Expanded(
                  child: BigButton(
                    label: 'Siguiente',
                    center: true,
                    singleLine: true,
                    onPressed: next == null
                        ? null
                        : () => context.pushReplacement(bigReaderRoute(next.book, next.chapter)),
                  ),
                ),
              ],
            ),
    );
  }
}

/// The chapter [delta] steps away, crossing into the neighbouring book at
/// either end, or null before Génesis 1 and after Apocalipsis 22.
({String book, int chapter})? _neighbour(String book, int chapter, int delta) {
  final target = chapter + delta;
  if (target >= 1 && target <= chapterCountOf(book)) return (book: book, chapter: target);

  final index = bibleBooks.indexOf(book) + delta;
  if (index < 0 || index >= bibleBooks.length) return null;
  final neighbour = bibleBooks[index];
  return (book: neighbour, chapter: delta > 0 ? 1 : chapterCountOf(neighbour));
}

class _VerseBlock extends StatelessWidget {
  const _VerseBlock({
    super.key,
    required this.verse,
    required this.highlighted,
    required this.onTap,
  });

  final BibleVerse verse;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);
    final ink = highlighted ? style.onAccent : style.text;

    return Padding(
      padding: EdgeInsets.only(bottom: style.gap * 1.2),
      child: Semantics(
        button: true,
        onTapHint: 'escuchar desde aquí',
        child: Material(
          color: highlighted ? style.accent : style.background,
          borderRadius: BorderRadius.circular(style.radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              // Padded whether highlighted or not, so the text doesn't shift
              // sideways as the narrator moves from verse to verse.
              padding: EdgeInsets.all(style.gap * 0.6),
              child: Text.rich(
                TextSpan(
                  children: [
                    // The number in the accent colour so it can't be read as part of
                    // the sentence, but large enough to find a verse by.
                    TextSpan(
                      text: '${verse.number}  ',
                      style: TextStyle(
                        fontSize: style.reading * 0.75,
                        fontWeight: FontWeight.w900,
                        color: highlighted ? style.onAccent : style.accent,
                      ),
                    ),
                    TextSpan(text: verse.text),
                  ],
                ),
                style: style.readingStyle().copyWith(color: ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
