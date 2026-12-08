import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/prompt_voice.dart';
import '../../../../core/services/speech_recognizer.dart';
import '../../domain/voice_command.dart';
import 'voice_button.dart';

/// "Te escucho": listens for one spoken request and returns it understood,
/// or `null` if the sheet was closed.
///
/// Built to be used by ear. It says what it wants ("Dime qué quieres
/// escuchar") in the app's own, deeper voice, buzzes when it starts
/// listening, waits patiently through pauses, and when it didn't understand
/// it buzzes twice, says so and listens again by itself — someone who can
/// barely see should never have to find a "try again" button. Only after
/// [_maxAttempts] misses does it stop and wait for a tap.
class VoiceCommandSheet extends ConsumerStatefulWidget {
  const VoiceCommandSheet({this.needsBook = false, super.key});

  /// From the book list there is no open book to fall back on, so a request
  /// without one ("capítulo 3") is asked again.
  final bool needsBook;

  static Future<VoiceCommand?> show(BuildContext context, {bool needsBook = false}) {
    return showModalBottomSheet<VoiceCommand>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => VoiceCommandSheet(needsBook: needsBook),
    );
  }

  @override
  ConsumerState<VoiceCommandSheet> createState() => _VoiceCommandSheetState();
}

enum _Phase { prompting, listening, notUnderstood, unavailable }

/// Tries before giving up and waiting for a tap.
const _maxAttempts = 3;

/// Listening sessions within one try: the recogniser closes after a
/// silence, and an empty one is simply started again, up to this many.
const _maxSessionsPerAttempt = 4;

class _VoiceCommandSheetState extends ConsumerState<VoiceCommandSheet> {
  _Phase _phase = _Phase.prompting;
  String _heard = '';
  bool _closed = false;
  late final SpeechRecognizer _recognizer;
  late final PromptVoice _voice;

  @override
  void initState() {
    super.initState();
    _recognizer = ref.read(speechRecognizerProvider);
    _voice = ref.read(promptVoiceProvider);
    _run();
  }

  @override
  void dispose() {
    _closed = true;
    _recognizer.stop();
    _voice.stop();
    super.dispose();
  }

  String get _example => widget.needsBook
      ? 'Por ejemplo: Salmos veintitrés.'
      : 'Por ejemplo: capítulo tres, del uno al ocho.';

  Future<void> _run() async {
    if (!await _recognizer.initialize()) {
      if (!mounted) return;
      setState(() => _phase = _Phase.unavailable);
      await _voice.say('El micrófono no está disponible en este teléfono.');
      return;
    }

    for (var attempt = 0; attempt < _maxAttempts; attempt++) {
      if (_closed) return;
      setState(() {
        _phase = _Phase.prompting;
        _heard = '';
      });

      if (attempt == 0) {
        await _voice.say('Dime qué quieres escuchar.');
      } else {
        await _voice.buzz(times: 2);
        if (_closed) return;
        await _voice.say('No te entendí. Dilo de nuevo. $_example');
      }
      if (_closed) return;

      final command = await _hear();
      if (_closed || !mounted) return;
      if (command != null) {
        Navigator.of(context).pop(command);
        return;
      }
    }

    if (_closed) return;
    setState(() => _phase = _Phase.notUnderstood);
    await _voice.buzz(times: 2);
    await _voice.say('No te entendí. Toca el botón amarillo para intentar de nuevo.');
  }

  /// One try: listens, starting again after an empty silence, and after a
  /// book named on its own ("Salmos…") waits for the rest of the request.
  Future<VoiceCommand?> _hear() async {
    var transcript = '';

    for (var session = 0; session < _maxSessionsPerAttempt; session++) {
      if (_closed) return null;
      await _voice.buzz();
      if (_closed) return null;
      setState(() => _phase = _Phase.listening);

      final before = transcript;
      final heard = await _recognizer.listen(
        onPartial: (words) {
          if (mounted) setState(() => _heard = '$before $words'.trim());
        },
      );
      if (_closed) return null;

      transcript = '$transcript $heard'.trim();
      if (mounted) setState(() => _heard = transcript);
      if (heard.trim().isEmpty && transcript.isEmpty) continue;

      final command = parseVoiceCommand(transcript);
      final onlyABook = command != null &&
          command.book != null &&
          command.chapter == null &&
          command.fromVerse == null;
      // "Salmos" and a pause: the chapter is probably on its way.
      if (onlyABook && heard.trim().isNotEmpty && session < _maxSessionsPerAttempt - 1) {
        continue;
      }
      if (command != null && (!widget.needsBook || command.book != null)) return command;
      return null;
    }

    final command = parseVoiceCommand(transcript);
    if (command != null && (!widget.needsBook || command.book != null)) return command;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final listening = _phase == _Phase.listening;

    final (String title, String hint) = switch (_phase) {
      _Phase.prompting => ('Un momento…', _example),
      _Phase.listening => ('Te escucho…', _example),
      _Phase.notUnderstood => (
          'No te entendí',
          _heard.trim().isEmpty
              ? 'No escuché nada. Toca el botón amarillo y habla cerca del teléfono.'
              : 'Escuché «$_heard». Toca el botón amarillo para intentar de nuevo.',
        ),
      _Phase.unavailable => (
          'El micrófono no está disponible',
          'Este equipo no puede reconocer la voz, o no se dio permiso para usar el micrófono.',
        ),
    };

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: _phase == _Phase.notUnderstood
                  ? VoiceButton(onPressed: _run, size: 140)
                  : _ListeningDisc(active: listening),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: colorScheme.onSurface,
              ),
            ),
            if (_heard.isNotEmpty && _phase != _Phase.notUnderstood) ...[
              const SizedBox(height: 12),
              // What has been heard so far, as large as the title: it is the
              // one thing on this sheet worth reading.
              Text(
                _heard,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, height: 1.35, color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            if (_phase == _Phase.listening)
              FilledButton.icon(
                onPressed: _recognizer.stop,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Listo'),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The yellow disc while the app talks or listens: solid and ringed in
/// black while listening, faded while the app is still speaking.
class _ListeningDisc extends StatelessWidget {
  const _ListeningDisc({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: active ? 1 : 0.45,
      duration: const Duration(milliseconds: 250),
      child: Container(
        width: 140,
        height: 140,
        decoration: BoxDecoration(
          color: voiceButtonColor,
          shape: BoxShape.circle,
          border: Border.all(color: voiceButtonInk, width: 6),
        ),
        child: const Icon(Icons.mic_rounded, size: 84, color: voiceButtonInk),
      ),
    );
  }
}
