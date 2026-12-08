import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/core/services/prompt_voice.dart';
import 'package:vivo_manantial/core/services/speech_recognizer.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';
import 'package:vivo_manantial/routes/app_router.dart';

/// "Hears" whatever the test queued, as if it had been said.
class _FakeRecognizer implements SpeechRecognizer {
  _FakeRecognizer({this.available = true});

  final bool available;
  final phrases = <String>[];

  @override
  Future<bool> initialize() async => available;

  @override
  Future<String> listen({required void Function(String words) onPartial}) async {
    final heard = phrases.isEmpty ? '' : phrases.removeAt(0);
    onPartial(heard);
    return heard;
  }

  @override
  Future<void> stop() async {}
}

/// Records what the narrator is asked to say.
class _FakeVoice {
  final spoken = <String>[];
  final _pending = <Completer<Object?>>[];

  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) {
        if (call.method == 'speak') {
          spoken.add(call.arguments as String);
          final done = Completer<Object?>();
          _pending.add(done);
          return done.future;
        }
        if (call.method == 'getLanguages') return Future.value(['es-MX']);
        return Future.value(1);
      },
    );
  }

  void release() {
    for (final done in _pending) {
      if (!done.isCompleted) done.complete(1);
    }
    _pending.clear();
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// The app's own voice: records what it says and how often it buzzed.
class _FakePrompts implements PromptVoice {
  final said = <String>[];
  var buzzes = 0;

  @override
  Future<void> say(String text) async => said.add(text);

  @override
  Future<void> buzz({int times = 1}) async => buzzes += times;

  @override
  Future<void> stop() async {}
}

/// One shared speech engine, as on the phone: the narrator and the app's
/// prompts both go through it, prompts finish at once, scripture is held
/// "playing", and a stop cuts off whatever is playing.
class _SharedEngine {
  final events = <String>[];
  final _playing = <Completer<Object?>>[];

  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) {
        switch (call.method) {
          case 'speak':
            final text = call.arguments as String;
            events.add('speak: $text');
            if (!text.startsWith('Juan,')) return Future.value(1);
            final done = Completer<Object?>();
            _playing.add(done);
            return done.future;
          case 'stop':
            events.add('stop');
            for (final done in _playing) {
              if (!done.isCompleted) done.complete(1);
            }
            _playing.clear();
            return Future.value(1);
          case 'getLanguages':
            return Future.value(['es-MX']);
        }
        return Future.value(1);
      },
    );
  }

  void release() {
    for (final done in _playing) {
      if (!done.isCompleted) done.complete(1);
    }
  }
}

typedef _Fakes = ({_FakeVoice voice, _FakePrompts prompts});

Future<_Fakes> _open(
  WidgetTester tester,
  String route,
  _FakeRecognizer recognizer, {
  double zoom = 3,
  bool realPrompts = false,
  void Function()? installEngine,
}) async {
  SharedPreferences.setMockInitialValues({'ui_zoom': zoom, 'font_scale': 1.0});
  final prefs = await SharedPreferences.getInstance();
  await tester.runAsync(() async {
    for (final book in ['juan', 'salmos']) {
      await rootBundle.loadString('assets/libros/$book.txt');
    }
  });

  tester.view.physicalSize = const Size(800, 1280);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final voice = _FakeVoice();
  if (installEngine != null) {
    installEngine();
  } else {
    voice.install();
  }
  addTearDown(voice.release);
  final prompts = _FakePrompts();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        speechRecognizerProvider.overrideWithValue(recognizer),
        if (!realPrompts) promptVoiceProvider.overrideWithValue(prompts),
      ],
      child: const VivoManantialApp(),
    ),
  );
  await tester.pump(const Duration(seconds: 3));
  appRouter.go(route);
  await _settle(tester);
  return (voice: voice, prompts: prompts);
}

Future<void> _tapTooltip(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip).first);
  await _settle(tester);
}

void main() {
  tearDown(() => appRouter.go('/'));

  testWidgets('«capítulo 5 del 24 al 26» en el lector lo lee', (tester) async {
    final recognizer = _FakeRecognizer()..phrases.add('capítulo 5 del 24 al 26');
    final fakes = await _open(tester, '/bible/Juan?chapter=3', recognizer);

    await _tapTooltip(tester, 'Pedir por voz');

    expect(fakes.prompts.said.first, 'Dime qué quieres escuchar.');
    expect(fakes.prompts.buzzes, greaterThan(0), reason: 'Vibra al empezar a escuchar');
    expect(find.text('Te escucho…'), findsNothing, reason: 'El panel se cierra al entender');
    expect(fakes.voice.spoken.single, startsWith('Juan, capítulo 5, versículos 24 al 26.'));
  });

  // Salmos 3 has exactly eight verses, so "del 1 al 8" is the whole psalm
  // and is announced as such; 1 to 5 exercises a real passage.
  testWidgets('«Salmos 3 del 1 al 5» desde Juan cambia de libro y lee', (tester) async {
    final recognizer = _FakeRecognizer()
      ..phrases.add('lee salmos capítulo 3 desde el verso 1 al 5');
    final fakes = await _open(tester, '/bible/Juan?chapter=3', recognizer);

    await _tapTooltip(tester, 'Pedir por voz');
    await _settle(tester);

    expect(fakes.voice.spoken.single, startsWith('Salmos, capítulo 3, versículos 1 al 5.'));
  });

  testWidgets('desde la lista de libros, «Salmos 23» abre y lee', (tester) async {
    final recognizer = _FakeRecognizer()..phrases.add('salmo veintitrés');
    final fakes = await _open(tester, '/bible', recognizer, zoom: 1);

    await _tapTooltip(tester, 'Pedir por voz');
    await _settle(tester);

    expect(fakes.voice.spoken.single, startsWith('Salmos, capítulo 23.'));
  });

  testWidgets('«Salmos», una pausa y «veintitrés» se juntan', (tester) async {
    final recognizer = _FakeRecognizer()..phrases.addAll(['Salmos', 'veintitrés']);
    final fakes = await _open(tester, '/bible/Juan?chapter=3', recognizer);

    await _tapTooltip(tester, 'Pedir por voz');
    await _settle(tester);

    expect(fakes.voice.spoken.single, startsWith('Salmos, capítulo 23.'));
  });

  testWidgets('un silencio no corta: vuelve a escuchar', (tester) async {
    final recognizer = _FakeRecognizer()..phrases.addAll(['', '', 'versículo 16']);
    final fakes = await _open(tester, '/bible/Juan?chapter=3', recognizer);

    await _tapTooltip(tester, 'Pedir por voz');

    expect(fakes.prompts.said, ['Dime qué quieres escuchar.']);
    expect(fakes.voice.spoken.single, startsWith('Juan, capítulo 3, desde el versículo 16.'));
  });

  testWidgets('si no entiende, lo dice con otra voz y escucha de nuevo solo', (tester) async {
    final recognizer = _FakeRecognizer()..phrases.addAll(['hola qué tal', 'versículo 16']);
    final fakes = await _open(tester, '/bible/Juan?chapter=3', recognizer);

    await _tapTooltip(tester, 'Pedir por voz');

    expect(fakes.prompts.said[1], startsWith('No te entendí. Dilo de nuevo.'));
    expect(fakes.voice.spoken.single, startsWith('Juan, capítulo 3, desde el versículo 16.'));
  });

  testWidgets('tras tres intentos fallidos espera el botón amarillo', (tester) async {
    final recognizer = _FakeRecognizer()
      ..phrases.addAll(['hola', 'qué tal', 'buenas', 'versículo 2']);
    final fakes = await _open(tester, '/bible/Juan?chapter=3', recognizer);

    await _tapTooltip(tester, 'Pedir por voz');
    expect(find.text('No te entendí'), findsOneWidget);
    expect(fakes.prompts.said.last, contains('Toca el botón amarillo'));
    expect(fakes.voice.spoken, isEmpty);

    // The big yellow button inside the sheet starts over (the reader's own
    // is behind the sheet, so the sheet's is the last one found).
    await tester.tap(find.byTooltip('Pedir por voz').last);
    await _settle(tester);
    expect(fakes.voice.spoken.single, startsWith('Juan, capítulo 3, desde el versículo 2.'));
  });

  testWidgets('un capítulo que no existe se avisa en voz alta', (tester) async {
    final recognizer = _FakeRecognizer()..phrases.add('capítulo 40');
    final fakes = await _open(tester, '/bible/Juan?chapter=3', recognizer);

    await _tapTooltip(tester, 'Pedir por voz');
    expect(fakes.prompts.said.last, 'Juan tiene 21 capítulos. No hay capítulo 40.');
    expect(fakes.voice.spoken, isEmpty);
  });

  testWidgets('sin micrófono lo explica', (tester) async {
    final fakes = await _open(tester, '/bible/Juan?chapter=3', _FakeRecognizer(available: false));

    await _tapTooltip(tester, 'Pedir por voz');
    expect(find.text('El micrófono no está disponible'), findsOneWidget);
    expect(fakes.prompts.said.single, contains('micrófono no está disponible'));
  });

  // Regression: the sheet used to silence the shared engine as it finished
  // closing, which landed just after the narrator had begun verse 1 — so
  // "Juan 3 del 1 al 20" was heard from verse 2.
  testWidgets('cerrar el panel no corta el primer versículo', (tester) async {
    final engine = _SharedEngine();
    addTearDown(engine.release);
    final recognizer = _FakeRecognizer()..phrases.add('Juan 3 del 1 al 20');
    await _open(
      tester,
      '/bible/Juan?chapter=3',
      recognizer,
      realPrompts: true,
      installEngine: engine.install,
    );

    await _tapTooltip(tester, 'Pedir por voz');
    // Well past the sheet's closing animation.
    await _settle(tester);

    final firstVerse = engine.events.indexWhere(
      (event) => event.startsWith('speak: Juan, capítulo 3, versículos 1 al 20. Había un hombre'),
    );
    expect(firstVerse, isNot(-1), reason: '${engine.events}');
    expect(
      engine.events.sublist(firstVerse + 1),
      isNot(contains('stop')),
      reason: 'Nada debe cortar el versículo 1: ${engine.events}',
    );
  });
}
