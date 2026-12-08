import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/expositor/data/datasources/expositor_local_data_source.dart';
import 'package:vivo_manantial/features/expositor/data/repositories/expositor_repository_impl.dart';
import 'package:vivo_manantial/features/lessons/data/datasources/lesson_local_data_source.dart';
import 'package:vivo_manantial/features/lessons/data/repositories/lesson_repository_impl.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';
import 'package:vivo_manantial/routes/app_router.dart';
import 'package:vivo_manantial/shared/widgets/app_zoom.dart';

const _assets = [
  'assets/libros/juan.txt',
  'assets/libros/salmos.txt',
  'assets/data/hymns.json',
  'assets/data/daily_verses.json',
  'assets/data/lessons.json',
  'assets/data/expositor_classes.json',
  'assets/data/game_questions.json',
  'assets/data/game_rosco.json',
  'assets/data/game_true_false.json',
  'assets/data/game_verse_gaps.json',
];

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  required double zoom,
  required double fontScale,
}) async {
  SharedPreferences.setMockInitialValues({'ui_zoom': zoom, 'font_scale': fontScale});
  final prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const VivoManantialApp(),
    ),
  );
  // Past the splash, which swallows every touch while it plays.
  await tester.pump(const Duration(seconds: 3));
}

/// Real I/O can't run under the fake clock, so the screens' asset loads get
/// a few slices of real time, and the transitions some fake time.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Whether [finder] matches something whose centre is on the real screen.
bool _onScreen(WidgetTester tester, Finder finder, Size screen) {
  final hits = finder.evaluate();
  if (hits.isEmpty) return false;
  final centre = tester.getCenter(finder.first);
  return centre.dy > 0 && centre.dy < screen.height - 10;
}

void main() {
  // The Bible reader stops the narrator when it closes, and a test binding
  // has no TTS engine behind it.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async => 1);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
  });

  group('AppZoom.zoomFor', () {
    test('una tablet de 10" amplía la interfaz hasta 2,2x', () {
      expect(AppZoom.zoomFor(2, const Size(800, 1280)), 2);
      expect(AppZoom.zoomFor(5, const Size(800, 1280)), closeTo(800 / 360, 1e-9));
      // Turning it doesn't change the size of everything.
      expect(AppZoom.zoomFor(2, const Size(1280, 800)), 2);
    });

    test('un teléfono apenas amplía la interfaz: el resto lo pone la letra', () {
      expect(AppZoom.zoomFor(5, const Size(390, 844)), closeTo(390 / 360, 1e-9));
      expect(AppZoom.zoomFor(5, const Size(320, 640)), 1);
    });
  });

  testWidgets('la letra crece exactamente lo elegido en un teléfono y en una tablet',
      (tester) async {
    for (final screen in [const Size(390, 844), const Size(800, 1280)]) {
      await _pump(tester, screen, zoom: 3, fontScale: 1);
      await _settle(tester);
      // A heading in the page body: app bar titles are deliberately capped
      // by Flutter at 1.34x text scaling, which the zoom then multiplies.
      final heading = find.descendant(of: find.byType(ListView), matching: find.byType(Text)).first;
      final scaler = MediaQuery.textScalerOf(tester.element(heading));
      final zoom = AppZoom.zoomFor(3, screen);
      // Drawn size on the real screen = laid-out size × zoom.
      expect(scaler.scale(18) * zoom, closeTo(18 * 3, 0.01), reason: '$screen');
    }
  });

  testWidgets('los versículos de la Biblia crecen con el tamaño elegido', (tester) async {
    await tester.runAsync(() => rootBundle.loadString('assets/libros/juan.txt'));
    await _pump(tester, const Size(390, 844), zoom: 3, fontScale: 1);
    appRouter.go('/bible/Juan?chapter=3');
    await _settle(tester);

    final verse = tester.widget<RichText>(
      find
          .byWidgetPredicate(
            (widget) => widget is RichText && widget.text.toPlainText().contains('Nicodemo'),
          )
          .first,
    );
    // On a phone almost all of 3x comes from the text scale, which RichText
    // only honours when handed it.
    expect(verse.textScaler.scale(10) / 10, greaterThan(2.5));
    appRouter.go('/');
    await _settle(tester);
  });

  for (final screen in [const Size(800, 1280), const Size(1280, 800), const Size(390, 844)]) {
    for (final size in [2.0, 3.0, 4.0, 5.0]) {
      testWidgets('la lista de libros se desplaza a ${size.round()}x en $screen', (tester) async {
        await _pump(tester, screen, zoom: size, fontScale: 1);
        appRouter.go('/bible');
        await _settle(tester);

        for (var i = 0; i < 6; i++) {
          await tester.dragFrom(
            Offset(screen.width / 2, screen.height * 0.8),
            Offset(0, -screen.height * 0.6),
          );
          await tester.pump(const Duration(milliseconds: 500));
        }
        // The book list moved (with the header ahead of it, when the text is
        // large enough for the header to scroll away).
        final moved = tester
            .stateList<ScrollableState>(find.byType(Scrollable))
            .any((scrollable) => scrollable.position.pixels > 100);
        expect(moved, isTrue);
        expect(
            find.text('Malaquías').evaluate().isNotEmpty ||
                !find.text('Génesis').evaluate().isNotEmpty,
            isTrue);

        appRouter.go('/');
        await _settle(tester);
      });
    }
  }

  for (final screen in [const Size(800, 1280), const Size(1280, 800), const Size(390, 844)]) {
    for (final size in [2.0, 3.0, 4.0, 5.0]) {
      testWidgets('libro → capítulo 150 → lector a ${size.round()}x en $screen', (tester) async {
        await _pump(tester, screen, zoom: size, fontScale: 1);
        appRouter.go('/bible');
        await _settle(tester);

        // Salmos is the 19th book: swipe up the page, the way a finger
        // would, until it is on screen, then open it.
        for (var i = 0; i < 150 && !_onScreen(tester, find.text('Salmos'), screen); i++) {
          await tester.dragFrom(
            Offset(screen.width / 2, screen.height * 0.75),
            Offset(0, -screen.height * 0.5),
          );
          await tester.pump(const Duration(milliseconds: 400));
        }
        expect(_onScreen(tester, find.text('Salmos'), screen), isTrue);
        await tester.ensureVisible(find.text('Salmos'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Salmos'));
        await _settle(tester);

        // The chapter sheet must scroll all the way to its last chapter.
        final sheet = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(find.text('150'), 300, scrollable: sheet.last);
        await tester.ensureVisible(find.text('150'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('150'));
        await _settle(tester);

        // Then the verse: from the top of the chapter.
        await tester.ensureVisible(find.text('Desde el principio'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Desde el principio'));
        await _settle(tester);

        // The reader opened on that chapter, and its text scrolls.
        expect(find.textContaining('Salmos 150'), findsWidgets);
        final reader = find.byType(Scrollable).first;
        await tester.drag(reader, Offset(0, -screen.height * 0.6));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.state<ScrollableState>(reader).position.pixels, greaterThan(0));

        appRouter.go('/');
        await _settle(tester);
      });
    }
  }

  // Real I/O, so outside any testWidgets: under the fake clock the bigger
  // files never finish loading once earlier tests have run.
  late List<String> routes;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final asset in _assets) {
      await rootBundle.loadString(asset);
    }
    final lesson = (await LessonRepositoryImpl(LessonLocalDataSource()).getAll()).first;
    final expositor = (await ExpositorRepositoryImpl(ExpositorLocalDataSource()).getAll()).first;
    routes = [
      '/',
      '/settings',
      '/saved',
      '/games',
      '/games/duelo',
      '/games/duelo?diario=1',
      '/games/rosco',
      '/games/versiculo',
      '/games/verdadero-falso',
      '/games/orden',
      '/culto',
      '/lessons',
      '/lessons/${lesson.id}',
      '/expositor',
      '/expositor/${expositor.id}',
      '/bible',
      '/bible/buscar?q=amor',
      '/bible/Juan?chapter=3',
      '/strong',
      '/hymnal',
      '/hymnal/1',
    ];
  });

  for (final (name, screen) in [
    ('tablet vertical', const Size(800, 1280)),
    ('tablet horizontal', const Size(1280, 800)),
    ('teléfono', const Size(390, 844)),
  ]) {
    for (final size in [2.0, 3.0, 4.0, 5.0]) {
      testWidgets('pantallas a ${size.round()}x en $name', (tester) async {
        await _pump(tester, screen, zoom: size, fontScale: 1);
        await _settle(tester);

        final problems = <String>[];
        // Collected through FlutterError.onError rather than takeException:
        // the details name the widget and line that overflowed.
        final original = FlutterError.onError;
        var current = '';
        FlutterError.onError = (details) {
          final text = details.toString();
          final location = RegExp(r'file:///\S*?/lib/(\S+)').firstMatch(text)?.group(1);
          final creator = RegExp(r'creator: ([^\n]*)').firstMatch(text)?.group(1);
          final where = location ?? creator?.split(' ← ').take(12).join(' < ');
          final message = details.exceptionAsString().split('\n').first;
          problems.add('$current: $message @ $where');
          // ignore: avoid_print
          print('PROBLEMA $current: $message @ $where');
        };
        for (final route in routes) {
          current = route;
          appRouter.go(route);
          await _settle(tester);
        }
        FlutterError.onError = original;
        appRouter.go('/');
        await _settle(tester);

        expect(problems, isEmpty, reason: problems.map((p) => 'PROBLEMA $p').join(' | '));
      });
    }
  }
}
