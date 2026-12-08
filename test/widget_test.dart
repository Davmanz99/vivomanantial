import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';

void main() {
  testWidgets('Home screen renders the app title', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const VivoManantialApp(),
      ),
    );
    await tester.pump();

    // In the app bar: the splash over it spells the name out too while it
    // plays.
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Vivo Manantial')),
      findsOneWidget,
    );
  });
}
