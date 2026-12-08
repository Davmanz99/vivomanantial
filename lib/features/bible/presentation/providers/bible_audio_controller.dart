import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/tts_service.dart';
import '../../domain/entities/bible_verse.dart';
import 'bible_providers.dart';

enum BibleAudioStatus { idle, playing, paused }

/// Narration speeds offered in the player, labelled relative to the engine's
/// natural rate rather than in raw engine units.
enum BibleAudioSpeed {
  slow('0.75x', 0.375),
  normal('1x', TtsService.normalRate),
  fast('1.25x', 0.625),
  faster('1.5x', 0.75);

  const BibleAudioSpeed(this.label, this.rate);

  final String label;
  final double rate;

  static BibleAudioSpeed nearest(double rate) => values.reduce(
        (a, b) => (a.rate - rate).abs() <= (b.rate - rate).abs() ? a : b,
      );
}

@immutable
class BibleAudioState {
  const BibleAudioState({
    this.status = BibleAudioStatus.idle,
    this.currentIndex = 0,
    this.speed = BibleAudioSpeed.normal,
    this.total = 0,
  });

  final BibleAudioStatus status;

  /// Position in the queue handed to [BibleAudioController.play] — the reader
  /// uses it to highlight and scroll to the verse being spoken.
  final int currentIndex;

  final BibleAudioSpeed speed;
  final int total;

  bool get isActive => status != BibleAudioStatus.idle;
  bool get isPlaying => status == BibleAudioStatus.playing;

  BibleAudioState copyWith({
    BibleAudioStatus? status,
    int? currentIndex,
    BibleAudioSpeed? speed,
    int? total,
  }) {
    return BibleAudioState(
      status: status ?? this.status,
      currentIndex: currentIndex ?? this.currentIndex,
      speed: speed ?? this.speed,
      total: total ?? this.total,
    );
  }
}

final bibleAudioControllerProvider =
    NotifierProvider.autoDispose<BibleAudioController, BibleAudioState>(
  BibleAudioController.new,
);

/// Reads a list of verses aloud, one utterance at a time.
///
/// Speaking verse by verse (instead of handing the engine the whole chapter)
/// is what makes the rest of the feature possible: it gives a cursor to
/// highlight, somewhere to resume from, and a place to apply a speed change
/// without waiting for the chapter to end.
class BibleAudioController extends AutoDisposeNotifier<BibleAudioState> {
  late final TtsService _tts;

  List<BibleVerse> _queue = const [];

  /// Said before the first verse instead of the bare "Capítulo N" — for a
  /// chosen passage, so the listener hears what is about to be read.
  String? _intro;

  /// Said once the last verse of the queue has been read, so a passage that
  /// ends mid-chapter doesn't just fall silent.
  String? _outro;

  /// Guards against the previous playback loop resuming after a stop, a
  /// pause or a restart: each run captures the token and bails out as soon
  /// as it no longer matches.
  int _session = 0;

  @override
  BibleAudioState build() {
    _tts = TtsService();
    // Leaving the reader disposes the provider, which must silence the
    // engine — otherwise the chapter keeps playing over the next screen.
    ref.onDispose(() {
      _session++;
      _tts.stop();
    });

    final savedRate = ref.read(readerPrefsProvider).readSpeechRate();
    return BibleAudioState(
      speed: savedRate == null ? BibleAudioSpeed.normal : BibleAudioSpeed.nearest(savedRate),
    );
  }

  /// Starts reading [verses], from [fromIndex] when the user tapped a
  /// specific verse, otherwise from wherever playback was paused.
  ///
  /// [intro] replaces the chapter announcement before the first verse and
  /// [outro] is spoken after the last one.
  Future<void> play(
    List<BibleVerse> verses, {
    int? fromIndex,
    String? intro,
    String? outro,
  }) async {
    if (verses.isEmpty) return;
    _queue = verses;
    _intro = intro;
    _outro = outro;
    state = state.copyWith(total: verses.length);

    final start = (fromIndex ?? state.currentIndex).clamp(0, verses.length - 1);
    await _startFrom(start);
  }

  Future<void> pause() async {
    if (!state.isPlaying) return;
    _session++;
    state = state.copyWith(status: BibleAudioStatus.paused);
    await _tts.stop();
  }

  /// Resumes at the start of the verse that was interrupted. Restarting the
  /// verse rather than the sentence fragment is deliberate: no engine
  /// reports how far into an utterance it got, and a repeated verse is far
  /// less jarring than a skipped one.
  Future<void> resume() => _startFrom(state.currentIndex);

  Future<void> stop() async {
    _session++;
    state = state.copyWith(status: BibleAudioStatus.idle, currentIndex: 0);
    await _tts.stop();
  }

  /// Jumps [delta] verses. Stays playing if it was playing, so the arrows
  /// double as a scrubber.
  Future<void> skip(int delta) async {
    if (_queue.isEmpty) return;
    final target = (state.currentIndex + delta).clamp(0, _queue.length - 1);

    if (state.isPlaying) {
      await _startFrom(target);
    } else {
      state = state.copyWith(currentIndex: target);
    }
  }

  Future<void> setSpeed(BibleAudioSpeed speed) async {
    if (speed == state.speed) return;
    state = state.copyWith(speed: speed);
    await ref.read(readerPrefsProvider).writeSpeechRate(speed.rate);

    // The engine applies a new rate to the *next* utterance, so re-speak the
    // current verse to make the change audible right away.
    if (state.isPlaying) await _startFrom(state.currentIndex);
  }

  Future<void> _startFrom(int index) async {
    final session = ++_session;
    state = state.copyWith(status: BibleAudioStatus.playing, currentIndex: index);

    await _tts.stop();
    await _tts.setRate(state.speed.rate);
    // The prompt voice shares the engine at a lower pitch; scripture is
    // always read in the natural one.
    await _tts.setPitch(1);

    for (var i = index; i < _queue.length; i++) {
      if (session != _session) return;
      state = state.copyWith(currentIndex: i);
      await _tts.speak(_utteranceFor(i));
    }

    if (session != _session) return;
    if (_outro != null) await _tts.speak(_outro!);
    if (session != _session) return;
    state = state.copyWith(status: BibleAudioStatus.idle, currentIndex: 0);
  }

  /// The verse text, announced with its chapter whenever a new one begins so
  /// a whole-book listen doesn't run the chapters together. Verse numbers
  /// are left out — spoken aloud they interrupt the sentence more than they
  /// help.
  String _utteranceFor(int index) {
    final verse = _queue[index];
    if (index == 0 && _intro != null) return '$_intro ${verse.text}';
    final startsChapter = index == 0 || _queue[index - 1].chapter != verse.chapter;

    return startsChapter ? 'Capítulo ${verse.chapter}. ${verse.text}' : verse.text;
  }
}
