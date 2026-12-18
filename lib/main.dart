import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/accessible/presentation/providers/accessible_providers.dart';
import 'features/accessible/presentation/theme/accessible_style.dart';
import 'features/quizzes/presentation/quiz_links.dart';
import 'features/service/presentation/providers/shared_service_providers.dart';
import 'features/settings/presentation/providers/notification_providers.dart';
import 'features/settings/presentation/providers/settings_providers.dart';
import 'features/splash/presentation/widgets/splash_gate.dart';
import 'features/sync/account_signal.dart';
import 'features/sync/record_sync.dart';
import 'routes/accessible_router.dart';
import 'routes/app_router.dart';
import 'shared/widgets/app_zoom.dart';

Future<void> main() => bootstrap();

/// Set once the large-print defaults have been applied to an install.
///
/// Versioned: the first large-print build stored a text scale past the
/// slider's end, and bumping the key re-applies the current defaults once
/// on the tablets that ran it.
const largePrintAppliedKey = 'large_print_defaults_applied_v2';

/// Shared by [main] and `main_letra_grande.dart`. [forceLargePrint] starts
/// a fresh install with the whole app at 3x — three times the normal type,
/// "200% más grande" — for the build installed
/// on a tablet set aside for someone with low vision, who should never see
/// the small app first. Only on the first launch: after that, whatever they
/// pick in Ajustes sticks.
Future<void> bootstrap({bool forceLargePrint = false}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final supabaseReady = await _initSupabase();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      supabaseReadyProvider.overrideWithValue(supabaseReady),
    ],
  );

  if (forceLargePrint && !prefs.containsKey(largePrintAppliedKey)) {
    container.read(themeSettingsProvider.notifier)
      ..setZoom(3.0)
      ..setFontScale(1.0);
    await prefs.setBool(largePrintAppliedKey, true);
  }

  // Tops up the queue of daily reminders on every launch. Deliberately not
  // awaited: it only matters to a reader who already opted in, and nothing
  // on screen depends on it — blocking the first frame on it would trade a
  // visible startup delay for an invisible benefit.
  unawaited(
    container.read(notificationSettingsProvider.notifier).refreshSchedule(),
  );

  listenForQuizLinks(appRouter);

  if (supabaseReady) {
    // Read once so it lives for the whole run: it republishes a shared
    // service whenever it changes, from whichever screen changed it.
    container.read(sharedServicesProvider);
    // Hears, for as long as the app is open, what the same account changes on
    // its other devices. Listened to rather than read, so that signing in or
    // out later opens or closes it.
    container.listen(accountSignalProvider, (_, __) {}, fireImmediately: true);
    // Back in the foreground: pick up what was done on other devices.
    AppLifecycleListener(
      onResume: () => container.read(syncTriggerProvider.notifier).state++,
    );
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const VivoManantialApp(),
    ),
  );
}

/// Connects to the account backend, when this build was given one.
///
/// Awaited before the first frame because it restores a saved session from
/// the device — no network involved — and the app should know from its very
/// first screen whether someone is signed in.
///
/// A failure here must never stop the app from opening: everything it does
/// works on the device alone, and signing in is an extra on top. So it is
/// logged and the app carries on as if the build had no backend.
///
/// Returns whether it is ready, which decides if accounts are offered at all.
Future<bool> _initSupabase() async {
  if (!SupabaseConfig.isConfigured) return false;
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
    return true;
  } catch (error, stack) {
    debugPrint('Supabase no se pudo inicializar: $error\n$stack');
    return false;
  }
}

class VivoManantialApp extends ConsumerWidget {
  const VivoManantialApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(themeSettingsProvider);
    final largePrint = ref.watch(accessiblePreferenceProvider);

    if (largePrint.enabled) {
      // `View` already provides a MediaQuery above the app, so this rebuilds
      // with the new size when the tablet is turned.
      final style = AccessibleStyle.from(MediaQuery.sizeOf(context), largePrint);

      return MaterialApp.router(
        key: const ValueKey('large-print'),
        title: 'Vivo Manantial',
        theme: style.toTheme(),
        routerConfig: accessibleRouter,
        builder: (context, child) => AccessibleStyleScope(
          style: style,
          // The system text size is ignored here on purpose: every size in
          // this mode is already several times the default, and multiplying
          // it again would push words off the screen. The mode's own
          // "Más grande / Más pequeña" takes its place.
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
            child: ColoredBox(
              color: style.background,
              child: SafeArea(top: false, child: child!),
            ),
          ),
        ),
      );
    }

    return MaterialApp.router(
      key: const ValueKey('standard'),
      title: 'Vivo Manantial',
      theme: AppTheme.light(preference.palette.seedColor),
      darkTheme: AppTheme.dark(preference.palette.seedColor),
      themeMode: preference.themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        // Outside the MediaQuery below on purpose: the wordmark is branding,
        // not text to read, so it keeps its proportions whatever scale the
        // reader has chosen.
        return SplashGate(
          seedColor: preference.palette.seedColor,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(preference.fontScale),
            ),
            child: AppZoom(
              size: preference.zoom,
              // Android 15 draws every app edge to edge, so the gesture pill or
              // the three-button bar sits *on top of* the window: without this,
              // the buttons at the foot of the games, the "marcar como leído"
              // card and the bottom of every list end up underneath it.
              //
              // Done once here rather than per screen so a new page can't forget
              // it. Insetting the whole app also means the `SafeArea`s already
              // inside the narration and reveal bars quietly become no-ops —
              // padding is consumed once — instead of doubling up.
              //
              // `top: false` leaves the status bar to the app bars, which
              // already handle it and are meant to be drawn under it.
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: SafeArea(top: false, child: child!),
              ),
            ),
          ),
        );
      },
    );
  }
}
