import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vivo_manantial/core/theme/app_theme.dart';
import 'package:vivo_manantial/features/presenter/domain/deck_builders.dart';
import 'package:vivo_manantial/features/presenter/presentation/pages/presenter_page.dart';
import 'package:vivo_manantial/features/presenter/presentation/providers/presenter_controller.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

/// The console has to fit a laptop: 1280x720 at 150 % leaves about 1280x620
/// for the page, and anything that overflows there is out of reach.
void main() {
  for (final size in const [Size(1280, 600), Size(1366, 680), Size(1920, 1000)]) {
    testWidgets('the console fits ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      // As on the desktop it runs on: scroll views there do not share one
      // controller, and scrollbars are always drawn.
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(theme: AppTheme.dark(Colors.indigo), home: const PresenterPage()),
      ));
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.text('Modo estudio'), findsOneWidget);
      // Every tab of the right-hand panel opens without overflowing.
      for (final tab in ['Aviso', 'Comentarios', 'Estilo']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: tab);
      }
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('a click acts at once, and a style is picked by its name too', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.dark(Colors.indigo), home: const PresenterPage()),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    container.read(presenterProvider.notifier).setStudioMode(true);
    container.read(presenterProvider.notifier).open(textDeck('', 'Uno\n\nDos\n\nTres'));
    await tester.pump();

    // No waiting out a double-click window: the very next frame shows it.
    // The tile itself: once cued, the preview monitor shows the same words.
    final tile = tester.getCenter(find.text('Tres').first);
    await tester.tapAt(tile);
    await tester.pump();
    expect(container.read(presenterProvider).previewIndex, 2);
    expect(container.read(presenterProvider).liveDeck, isNull);

    // Clicked again straight away, it goes on air.
    await tester.tapAt(tile);
    await tester.pump();
    expect(container.read(presenterProvider).liveIndex, 2);

    await tester.tap(find.text('Negro').last);
    await tester.pump();
    expect(container.read(presenterProvider).theme.id, 'negro');

    // The console starts the cast server and its timers; they stop with it.
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
    debugDefaultTargetPlatformOverride = null;
  });
}
