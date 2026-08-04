import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';

/// The height of a three-button navigation bar, in logical pixels.
const _navigationBarHeight = 48.0;

/// The status bar, for the other half of the check: the app bar is supposed
/// to keep drawing under it.
const _statusBarHeight = 24.0;

void main() {
  testWidgets('the app keeps its content clear of the system navigation bar', (tester) async {
    final ratio = tester.view.devicePixelRatio;
    tester.view.padding = FakeViewPadding(
      top: _statusBarHeight * ratio,
      bottom: _navigationBarHeight * ratio,
    );
    addTearDown(tester.view.resetPadding);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const VivoManantialApp(),
      ),
    );
    await tester.pump();

    // Android 15 draws every app edge to edge, so nothing stops a screen from
    // laying its buttons out underneath the navigation bar. The app insets
    // itself once, at the root, rather than screen by screen.
    final screenHeight = tester.view.physicalSize.height / ratio;
    final scaffold = tester.getRect(find.byType(Scaffold).first);

    expect(scaffold.bottom, lessThanOrEqualTo(screenHeight - _navigationBarHeight));

    // The status bar stays the app bar's business: it is meant to be drawn
    // under, and insetting it too would leave a blank band above every page.
    expect(scaffold.top, 0);
  });
}
