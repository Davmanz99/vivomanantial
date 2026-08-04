import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'features/settings/presentation/providers/notification_providers.dart';
import 'features/settings/presentation/providers/settings_providers.dart';
import 'routes/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );

  // Tops up the queue of daily reminders on every launch. Deliberately not
  // awaited: it only matters to a reader who already opted in, and nothing
  // on screen depends on it — blocking the first frame on it would trade a
  // visible startup delay for an invisible benefit.
  unawaited(
    container.read(notificationSettingsProvider.notifier).refreshSchedule(),
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const VivoManantialApp(),
    ),
  );
}

class VivoManantialApp extends ConsumerWidget {
  const VivoManantialApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(themeSettingsProvider);

    return MaterialApp.router(
      title: 'Vivo Manantial',
      theme: AppTheme.light(preference.palette.seedColor),
      darkTheme: AppTheme.dark(preference.palette.seedColor),
      themeMode: preference.themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(preference.fontScale),
          ),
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
        );
      },
    );
  }
}
