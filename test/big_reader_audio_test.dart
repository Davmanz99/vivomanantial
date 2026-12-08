import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/accessible/presentation/widgets/big_widgets.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';
import 'package:vivo_manantial/routes/accessible_router.dart';

/// Stands in for the platform voice: records what it is asked to say and
/// holds each utterance "playing" until the test lets it finish.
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

  /// Lets the utterance in progress end, as the engine would.
  void finishCurrent() {
    for (final done in _pending) {
      if (!done.isCompleted) done.complete(1);
    }
    _pending.clear();
  }
}

Future<_FakeVoice> _openJuan3(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'accessible_mode_enabled': true});
  final prefs = await SharedPreferences.getInstance();
  await tester.runAsync(() => rootBundle.loadString('assets/libros/juan.txt'));

  tester.view.physicalSize = const Size(800, 1280);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final voice = _FakeVoice()..install();
  addTearDown(voice.finishCurrent);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const VivoManantialApp(),
    ),
  );
  accessibleRouter.go('/libro/Juan/3');
  await _settle(tester);
  return voice;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 200));
    if (i >= 3 && find.text('Cargando…').evaluate().isEmpty) return;
  }
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(BigButton, label);
  // The number grids are lazy: a tile far down isn't built until scrolled to.
  if (button.evaluate().isEmpty) {
    await tester.scrollUntilVisible(button, 300, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(button.first);
  await tester.pump();
  await tester.tap(button.first);
  await _settle(tester);
}

void main() {
  tearDown(() {
    accessibleRouter.go('/');
  });

  testWidgets('elegir del 1 al 8 lee solo esos versículos y se detiene', (tester) async {
    final voice = await _openJuan3(tester);

    await _tapButton(tester, 'Elegir versículos');
    expect(find.textContaining('¿Desde qué versículo?'), findsOneWidget);

    await _tapButton(tester, '1');
    expect(find.textContaining('¿Hasta cuál?'), findsOneWidget);

    await _tapButton(tester, '8');
    // Back on the chapter, reading.
    expect(find.text('Juan 3'), findsOneWidget);
    expect(find.widgetWithText(BigButton, 'Pausar'), findsOneWidget);
    expect(voice.spoken.single, startsWith('Juan, capítulo 3, versículos 1 al 8. Había un hombre'));

    // Let all eight verses and the closing line play out.
    for (var i = 0; i < 9; i++) {
      voice.finishCurrent();
      await tester.pump();
    }
    await _settle(tester);

    expect(voice.spoken, hasLength(9));
    expect(voice.spoken.last, 'Fin de la lectura.');
    expect(find.widgetWithText(BigButton, 'Siguiente'), findsOneWidget);
    expect(find.widgetWithText(BigButton, 'Seguir desde el versículo 9'), findsOneWidget);
  });

  testWidgets('tocar un versículo pregunta hasta cuál, desde ese', (tester) async {
    final voice = await _openJuan3(tester);

    await tester.ensureVisible(find.textContaining('Había un hombre'));
    await tester.pump();
    await tester.tap(find.textContaining('Había un hombre'));
    await _settle(tester);
    expect(find.textContaining('Desde el versículo 1'), findsOneWidget);

    await _tapButton(tester, 'Leer hasta el final del capítulo');
    expect(voice.spoken.single, startsWith('Juan, capítulo 3. Había un hombre'));

    await _tapButton(tester, 'Detener');
    expect(find.widgetWithText(BigButton, 'Siguiente'), findsOneWidget);
    // Stopped by hand: nothing to "carry on" from.
    expect(find.textContaining('Seguir desde'), findsNothing);
  });
}
