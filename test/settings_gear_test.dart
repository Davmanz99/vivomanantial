import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';
import 'package:vivo_manantial/routes/app_router.dart';

void main() {
  for (final zoom in [1.0, 2.0, 3.0, 5.0]) {
    for (final screen in [const Size(800, 1280), const Size(1280, 800), const Size(390, 844)]) {
      testWidgets('el engranaje abre Ajustes a ${zoom}x en $screen', (tester) async {
        // 1.5 is what an earlier large-print build stored, past the slider's
        // end — the tablet that hit this had it saved.
        SharedPreferences.setMockInitialValues({'ui_zoom': zoom, 'font_scale': 1.5});
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const VivoManantialApp(),
          ),
        );
        // The router is global, so the previous test left it on Ajustes.
        appRouter.go('/');
        await tester.pump(const Duration(seconds: 3));

        // Drawn over the whole real screen, not shrunk into a corner.
        final drawn = tester.getRect(find.byType(Scaffold).first);
        expect(drawn.width, closeTo(screen.width, 0.5));
        expect(drawn.height, closeTo(screen.height, 0.5));

        await tester.tap(find.byTooltip('Ajustes'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Ampliar toda la app'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
