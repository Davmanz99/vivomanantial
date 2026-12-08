import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Thin wrapper around [FlutterTts] so the rest of the app can just say
/// "speak this text, complete when it finishes" instead of dealing with the
/// plugin's handler-based API, and so the Spanish voice setup lives in one
/// place.
class TtsService {
  TtsService() : _tts = FlutterTts();

  /// Neutral speed. `flutter_tts` normalises platforms so that 0.5 is the
  /// engine's natural rate on both Android and iOS.
  static const double normalRate = 0.5;

  /// Used when the engine cannot enumerate its languages (some desktop and
  /// web engines don't implement it) — any Spanish is better than the
  /// system default, which would read the text as if it were English.
  static const String _fallbackLanguage = 'es-ES';

  /// Preferred voices, best first: an engine usually ships only a couple of
  /// Spanish variants, so we fall through the list and then to any `es-*`.
  static const List<String> _preferredLanguages = ['es-MX', 'es-US', 'es-ES', 'es'];

  final FlutterTts _tts;
  bool _configured = false;

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    // Makes `speak` complete when the utterance *ends* rather than when it
    // starts, which is what lets the reader advance verse by verse.
    await _tts.awaitSpeakCompletion(true);

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // Without a shared session iOS stays silent while the ringer is off.
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [IosTextToSpeechAudioCategoryOptions.duckOthers],
        IosTextToSpeechAudioMode.spokenAudio,
      );
    }

    await _tts.setLanguage(await _resolveLanguage());
    await _tts.setPitch(1);
    await _tts.setVolume(1);
    _configured = true;
  }

  Future<String> _resolveLanguage() async {
    try {
      final available = ((await _tts.getLanguages) as List)
          .map((language) => '$language'.replaceAll('_', '-').toLowerCase())
          .toSet();

      for (final language in _preferredLanguages) {
        if (available.contains(language.toLowerCase())) return language;
      }
      // Any Spanish the engine happens to have installed (es-AR, es-CO, …).
      return available.firstWhere(
        (language) => language.startsWith('es'),
        orElse: () => _fallbackLanguage,
      );
    } catch (_) {
      return _fallbackLanguage;
    }
  }

  Future<void> setRate(double rate) async {
    await _ensureConfigured();
    await _tts.setSpeechRate(rate);
  }

  /// 1 is the voice's natural pitch; higher sounds brighter.
  Future<void> setPitch(double pitch) async {
    await _ensureConfigured();
    await _tts.setPitch(pitch);
  }

  /// Speaks [text] and completes once the engine finishes it — or as soon as
  /// [stop] cuts it short.
  Future<void> speak(String text) async {
    await _ensureConfigured();
    await _tts.speak(text);
  }

  Future<void> stop() => _tts.stop();
}
