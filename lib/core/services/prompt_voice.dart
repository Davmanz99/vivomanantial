import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tts_service.dart';

/// The app speaking for itself — "Dime qué quieres escuchar", "No te
/// entendí" — as opposed to reading scripture.
///
/// A deeper voice on purpose: someone who can't see the screen has to be
/// able to tell, by ear alone, whether the app is talking to them or already
/// reading the passage. Deeper rather than higher — a raised pitch came
/// across as mocking.
abstract class PromptVoice {
  Future<void> say(String text);

  /// A short buzz: "listening now" (once) or "didn't get that" (twice).
  Future<void> buzz({int times = 1});

  Future<void> stop();
}

final promptVoiceProvider = Provider<PromptVoice>((ref) => TtsPromptVoice());

class TtsPromptVoice implements PromptVoice {
  final _tts = TtsService();

  static const _promptPitch = 0.8;

  /// True only while one of this voice's own prompts is being spoken.
  bool _speaking = false;

  @override
  Future<void> say(String text) async {
    _speaking = true;
    try {
      await _tts.stop();
      await _tts.setRate(TtsService.normalRate);
      await _tts.setPitch(_promptPitch);
      await _tts.speak(text);
    } catch (_) {
      // No engine (a desktop without voices): the screen still says it.
    } finally {
      _speaking = false;
      // The engine is shared with the narrator, which must not inherit the
      // prompt's pitch.
      try {
        await _tts.setPitch(1);
      } catch (_) {}
    }
  }

  @override
  Future<void> buzz({int times = 1}) async {
    for (var i = 0; i < times; i++) {
      if (i > 0) await Future<void>.delayed(const Duration(milliseconds: 220));
      try {
        await HapticFeedback.heavyImpact();
        await SystemSound.play(SystemSoundType.click);
      } catch (_) {
        // No vibrator or no sound channel: the spoken prompt still says it.
      }
    }
  }

  /// Silences a prompt in progress — and nothing else.
  ///
  /// The engine is shared: an unconditional stop here, made by the voice
  /// sheet as it finished closing, used to land just after the narrator had
  /// started the passage the sheet asked for, cutting off its first verse
  /// ("del 1 al 20" was heard from verse 2).
  @override
  Future<void> stop() async {
    if (!_speaking) return;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
