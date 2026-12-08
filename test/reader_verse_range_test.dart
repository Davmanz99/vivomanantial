import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/bible/domain/verse_range.dart';
import 'package:vivo_manantial/features/bible/presentation/widgets/verse_range_sheet.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';
import 'package:vivo_manantial/routes/app_router.dart';

/// Records what the voice is asked to say and holds each utterance
/// "playing" until the test lets it finish.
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

  void finishCurrent() {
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

/// The normal reader on Juan 3, at [zoom] — 1 for the general app, 3 for
/// the build installed for someone with low vision.
Future<_FakeVoice> _openJuan3(WidgetTester tester, double zoom) async {
  SharedPreferences.setMockInitialValues({'ui_zoom': zoom, 'font_scale': 1.0});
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
  // Past the splash, which swallows every touch while it plays.
  await tester.pump(const Duration(seconds: 3));
  appRouter.go('/bible/Juan?chapter=3');
  await _settle(tester);
  return voice;
}

Future<void> _tapInSheet(WidgetTester tester, String text) async {
  final target = find.descendant(of: find.byType(VerseRangeSheet), matching: find.text(text));
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find
          .descendant(of: find.byType(VerseRangeSheet), matching: find.byType(Scrollable))
          .first,
    );
  }
  await tester.ensureVisible(target.first);
  await tester.pump();
  await tester.tap(target.first);
  await _settle(tester);
}

Future<void> _tapNumberInPicker(WidgetTester tester, String number) async {
  final cell = find.descendant(of: find.byType(BottomSheet), matching: find.text(number));
  if (cell.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      cell,
      200,
      scrollable:
          find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).last,
    );
  }
  await tester.ensureVisible(cell);
  await tester.pump();
  await tester.tap(cell);
  await _settle(tester);
}

void main() {
  tearDown(() => appRouter.go('/'));

  test('el anuncio dice qué pasaje se va a leer', () {
    String say(int from, int to) =>
        announceRange('Salmos', 3, (from: from, to: to), first: 1, last: 8);
    expect(say(1, 8), 'Salmos, capítulo 3.');
    expect(say(1, 5), 'Salmos, capítulo 3, versículos 1 al 5.');
    expect(say(4, 4), 'Salmos, capítulo 3, versículo 4.');
    expect(say(4, 8), 'Salmos, capítulo 3, desde el versículo 4.');
  });

  for (final zoom in [1.0, 3.0]) {
    testWidgets('Escuchar → del 1 al 8 lee ese pasaje (zoom ${zoom}x)', (tester) async {
      final voice = await _openJuan3(tester, zoom);

      await tester.tap(find.text('Escuchar'));
      await _settle(tester);
      expect(find.text('Todo el capítulo'), findsOneWidget);

      await _tapInSheet(tester, '1');
      expect(find.text('Hasta el final del capítulo'), findsOneWidget);
      await _tapInSheet(tester, '8');

      expect(find.byType(VerseRangeSheet), findsNothing);
      expect(
          voice.spoken.single, startsWith('Juan, capítulo 3, versículos 1 al 8. Había un hombre'));
      expect(find.text('Versículo 1 · hasta el 8'), findsOneWidget);

      for (var i = 0; i < 9; i++) {
        voice.finishCurrent();
        await tester.pump();
      }
      await _settle(tester);
      expect(voice.spoken, hasLength(9));
      expect(voice.spoken.last, endOfReadingAnnouncement);
    });
  }

  testWidgets('el selector elige capítulo, desde y hasta, y lo lee', (tester) async {
    final voice = await _openJuan3(tester, 3);

    // The chapter pill at the top of the reader.
    await tester.tap(find.text('Juan 3').first);
    await _settle(tester);
    await tester.tap(find.text('5').last);
    await _settle(tester);
    expect(find.text('Juan 5: ¿desde qué versículo?'), findsOneWidget);

    await _tapNumberInPicker(tester, '24');
    expect(find.text('Juan 5: desde el 24, ¿hasta qué versículo?'), findsOneWidget);
    await _tapNumberInPicker(tester, '26');

    expect(find.byType(BottomSheet), findsNothing);
    // Juan 5:24 — the heading has scrolled away by now, so the verse itself
    // is the proof of where the reader landed.
    final target = find.byWidgetPredicate(
      (widget) =>
          widget is RichText &&
          widget.text.toPlainText().startsWith('24 ') &&
          widget.text.toPlainText().contains('oye mi palabra'),
    );
    expect(target, findsOneWidget);
    expect(tester.getCenter(target).dy, inInclusiveRange(0, 1280));

    await tester.tap(find.text('Escuchar del 24 al 26'));
    await _settle(tester);
    expect(voice.spoken.single, startsWith('Juan, capítulo 5, versículos 24 al 26.'));
  });

  testWidgets('un versículo ofrece escuchar desde ahí hasta otro', (tester) async {
    final voice = await _openJuan3(tester, 3);

    final verse16 = find.byWidgetPredicate(
      (widget) => widget is RichText && widget.text.toPlainText().startsWith('16 '),
    );
    await tester.scrollUntilVisible(verse16, 300, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(verse16);
    await _settle(tester);

    final until = find.text('Escuchar desde aquí hasta…');
    await tester.ensureVisible(until);
    await tester.pump();
    await tester.tap(until);
    await _settle(tester);
    expect(find.text('Desde el versículo 16, ¿hasta cuál?'), findsOneWidget);

    await _tapInSheet(tester, '18');
    expect(voice.spoken.single, startsWith('Juan, capítulo 3, versículos 16 al 18.'));
  });
}
