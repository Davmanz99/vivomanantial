import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/games/presentation/widgets/answer_option_tile.dart';
import 'package:vivo_manantial/features/games/presentation/widgets/game_summary_view.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';
import 'package:vivo_manantial/routes/app_router.dart';

Future<void> _pumpHome(WidgetTester tester, double zoom) async {
  await tester.runAsync(() => rootBundle.loadString('assets/data/game_questions.json'));
  SharedPreferences.setMockInitialValues({'ui_zoom': zoom});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(800, 1280);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const VivoManantialApp(),
    ),
  );
  appRouter.go('/');
  // Past the splash, which swallows every touch while it plays.
  await tester.pump(const Duration(seconds: 3));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _openDailyChallenge(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Reto del día').first);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text('Reto del día').first);
  await _settle(tester);
}

/// Plays the whole challenge: picks the first option of every question and
/// moves on, until the results screen appears.
Future<void> _playToTheEnd(WidgetTester tester) async {
  for (var i = 0; i < 40 && find.byType(GameSummaryView).evaluate().isEmpty; i++) {
    final next = find.text('Siguiente');
    final results = find.text('Ver resultados');
    if (results.evaluate().isNotEmpty) {
      await tester.ensureVisible(results);
      await tester.tap(results);
    } else if (next.evaluate().isNotEmpty) {
      await tester.ensureVisible(next);
      await tester.tap(next);
    } else {
      final option = find.byType(AnswerOptionTile).first;
      await tester.ensureVisible(option);
      await tester.tap(option);
    }
    await tester.pump(const Duration(milliseconds: 400));
  }
  expect(find.byType(GameSummaryView), findsOneWidget);
}

void main() {
  for (final zoom in [1.0, 3.0]) {
    testWidgets('volver del reto del día con la flecha a ${zoom}x', (tester) async {
      await _pumpHome(tester, zoom);
      await _openDailyChallenge(tester);

      await tester.tap(find.byTooltip('Atrás'));
      await _settle(tester);
      if (find.text('Salir').evaluate().isNotEmpty) {
        await tester.tap(find.text('Salir'));
        await _settle(tester);
      }

      expect(tester.takeException(), isNull);
      expect(find.text('Reto del día'), findsOneWidget);
    });

    testWidgets('volver del reto del día con el botón del sistema a ${zoom}x', (tester) async {
      await _pumpHome(tester, zoom);
      await _openDailyChallenge(tester);

      await tester.binding.handlePopRoute();
      await _settle(tester);
      if (find.text('Salir').evaluate().isNotEmpty) {
        await tester.tap(find.text('Salir'));
        await _settle(tester);
      }

      expect(tester.takeException(), isNull);
      expect(find.text('Reto del día'), findsOneWidget);
    });

    testWidgets('terminar el reto del día y volver a ${zoom}x', (tester) async {
      await _pumpHome(tester, zoom);
      await _openDailyChallenge(tester);
      await _playToTheEnd(tester);

      await tester.tap(find.byTooltip('Atrás'));
      await _settle(tester);
      // Several seconds more: a clock left running after the screen closes
      // would only fail on its next tick.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Reto del día'), findsOneWidget);
    });

    testWidgets('salir del reto a medias y esperar a ${zoom}x', (tester) async {
      await _pumpHome(tester, zoom);
      await _openDailyChallenge(tester);
      await tester.tap(find.byType(AnswerOptionTile).first);
      await tester.pump(const Duration(milliseconds: 400));

      await tester.binding.handlePopRoute();
      await _settle(tester);
      if (find.text('Salir').evaluate().isNotEmpty) {
        await tester.tap(find.text('Salir'));
        await _settle(tester);
      }
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Reto del día'), findsOneWidget);
    });
  }
}
