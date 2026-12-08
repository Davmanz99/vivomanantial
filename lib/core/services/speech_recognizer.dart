import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../features/bible/domain/bible_books.dart';

/// One listening session: what has been heard so far, as it comes in, and
/// the final transcript (empty when nothing was understood).
abstract class SpeechRecognizer {
  /// Whether this device can turn speech into text at all — false on a
  /// desktop without a recogniser, or when the microphone was refused.
  Future<bool> initialize();

  /// Listens until the speaker pauses. [onPartial] receives the words heard
  /// so far; the returned future completes with the final transcript.
  Future<String> listen({required void Function(String words) onPartial});

  Future<void> stop();
}

final speechRecognizerProvider = Provider<SpeechRecognizer>((ref) => DeviceSpeechRecognizer());

/// The platform recogniser (Google's on Android), in Spanish.
class DeviceSpeechRecognizer implements SpeechRecognizer {
  final _speech = SpeechToText();
  String? _localeId;
  Completer<String>? _session;
  String _heard = '';

  @override
  Future<bool> initialize() async {
    try {
      final ready = await _speech.initialize(
        onError: _onError,
        onStatus: _onStatus,
      );
      if (!ready) return false;
      _localeId ??= await _spanishLocale();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Prefers Latin American Spanish, then any Spanish, then the default.
  Future<String?> _spanishLocale() async {
    try {
      final ids = (await _speech.locales()).map((locale) => locale.localeId).toList();
      String? pick(bool Function(String id) test) =>
          ids.cast<String?>().firstWhere((id) => test(id!), orElse: () => null);
      for (final wanted in ['es_CL', 'es_MX', 'es_US', 'es_419', 'es_AR', 'es_ES']) {
        final hit = pick((id) => id.replaceAll('-', '_').toLowerCase() == wanted.toLowerCase());
        if (hit != null) return hit;
      }
      return pick((id) => id.toLowerCase().startsWith('es'));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> listen({required void Function(String words) onPartial}) async {
    await _finish();
    final session = Completer<String>();
    _session = session;
    _heard = '';

    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        _heard = result.recognizedWords;
        onPartial(_heard);
        if (result.finalResult) _finish();
      },
      listenOptions: SpeechListenOptions(
        localeId: _localeId,
        partialResults: true,
        cancelOnError: true,
        // Generous: an older listener may stop to think between the book
        // and the numbers. The sheet also listens again after a silence.
        pauseFor: const Duration(seconds: 6),
        listenFor: const Duration(seconds: 40),
        // Biases the recogniser toward book names where the platform
        // supports it; ignored elsewhere.
        contextualPhrases: [...bibleBooks, 'capítulo', 'versículo'],
      ),
    );
    return session.future;
  }

  void _onStatus(String status) {
    if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) {
      _finish();
    }
  }

  void _onError(SpeechRecognitionError error) => _finish();

  Future<void> _finish() async {
    final session = _session;
    if (session != null && !session.isCompleted) session.complete(_heard);
  }

  @override
  Future<void> stop() async {
    await _speech.stop();
    await _finish();
  }
}
