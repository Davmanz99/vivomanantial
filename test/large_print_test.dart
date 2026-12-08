import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/accessible/presentation/widgets/big_widgets.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';
import 'package:vivo_manantial/routes/accessible_router.dart';

/// Every screen of the large-print mode, including the longest book name,
/// the longest chapter list and a hymn.
const _routes = [
  '/',
  '/versiculo',
  '/biblia',
  '/biblia/antiguo',
  '/biblia/nuevo',
  '/libro/1%20Tesalonicenses',
  '/libro/Salmos',
  '/libro/Juan/3',
  '/libro/Juan/3?verse=16',
  '/libro/Juan/3/desde',
  '/libro/Juan/3/hasta/16',
  '/himnos',
  '/himnos/lista',
  '/himnos/1',
  '/ajustes',
];

const _screens = {
  'tablet vertical': Size(800, 1280),
  'tablet horizontal': Size(1280, 800),
  'teléfono': Size(360, 740),
};

Future<void> _pumpLargePrint(WidgetTester tester, Size size, {double textSize = 1.0}) async {
  SharedPreferences.setMockInitialValues({
    'accessible_mode_enabled': true,
    'accessible_mode_size': textSize,
  });
  final prefs = await SharedPreferences.getInstance();

  // Real I/O, which the fake clock in `pump` cannot advance — and files over
  // 50 KB are parsed on a background isolate that never finishes under it.
  // Read here, the bundle caches them and the screens find them ready.
  await tester.runAsync(() async {
    for (final asset in [
      'assets/libros/juan.txt',
      'assets/data/hymns.json',
      'assets/data/daily_verses.json',
    ]) {
      await rootBundle.loadString(asset);
    }
  });

  // The reader silences the voice engine when it closes; there is none here.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('flutter_tts'),
    (call) async => 1,
  );

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const VivoManantialApp(),
    ),
  );
}

/// Lets the asset-backed providers (books, hymns, today's verse) finish
/// loading. They read real files, so the loading has to run outside the
/// fake clock.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    // Long enough for the page transition to finish.
    await tester.pump(const Duration(milliseconds: 200));
    if (i >= 3 && find.text('Cargando…').evaluate().isEmpty) return;
  }
}

void main() {
  for (final MapEntry(key: name, value: size) in _screens.entries) {
    for (final textSize in [1.0, 1.6]) {
      testWidgets('cada pantalla cabe en $name con la letra a ${textSize}x', (tester) async {
        await _pumpLargePrint(tester, size, textSize: textSize);

        for (final route in _routes) {
          accessibleRouter.go(route);
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: 'Desborde en $route ($name)');
        }
        accessibleRouter.go('/');
        await tester.pump();
      });
    }
  }

  testWidgets('la letra del lector es gigante en una tablet', (tester) async {
    await _pumpLargePrint(tester, const Size(800, 1280));
    accessibleRouter.go('/libro/Juan/3');
    await _settle(tester);

    final verse = tester.widget<Text>(find.textContaining('Había un hombre').first);
    // Around 60 dp on a 10" tablet — three to four times the normal reader.
    expect(verse.style!.fontSize, greaterThanOrEqualTo(55));

    accessibleRouter.go('/');
    await tester.pump();
  });

  testWidgets('el teclado abre el himno que se marca', (tester) async {
    await _pumpLargePrint(tester, const Size(800, 1280));
    accessibleRouter.go('/himnos');
    await _settle(tester);

    await tester.tap(find.widgetWithText(BigButton, '1'));
    await tester.tap(find.widgetWithText(BigButton, '2'));
    await tester.pump();
    expect(find.text('12'), findsOneWidget);

    await tester.tap(find.widgetWithText(BigButton, 'Abrir'));
    await _settle(tester);
    expect(find.text('Himno 12'), findsOneWidget);

    accessibleRouter.go('/');
    await tester.pump();
  });

  testWidgets('salir pide confirmación y vuelve a la app normal', (tester) async {
    await _pumpLargePrint(tester, const Size(800, 1280));
    accessibleRouter.go('/ajustes');
    await _settle(tester);

    // Further down than the lazy list builds up front.
    await tester.scrollUntilVisible(find.text('Volver a la app normal'), 400);
    await tester.ensureVisible(find.text('Volver a la app normal'));
    await tester.pump();
    await tester.tap(find.text('Volver a la app normal'));
    await tester.pump();
    expect(find.text('Volver a la app normal'), findsNothing);

    await tester.scrollUntilVisible(find.text('Sí, salir'), 400);
    await tester.ensureVisible(find.text('Sí, salir'));
    await tester.pump();
    await tester.tap(find.text('Sí, salir'));
    await _settle(tester);
    // The standard home, recognisable by its app bar.
    expect(find.byTooltip('Orden del culto'), findsOneWidget);
  });
}
