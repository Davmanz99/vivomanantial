import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/expositor/presentation/pages/expositor_detail_page.dart';
import 'package:vivo_manantial/features/lessons/presentation/pages/lesson_detail_page.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/shared/widgets/missing_content.dart';

/// These cover the case the old routing could not survive: arriving at a
/// detail screen with only an id and no pre-loaded object, which is what a
/// saved item, a shared link or a browser refresh produces. The previous
/// `state.extra! as Lesson` cast threw on exactly this path.
Future<void> _pumpDetail(WidgetTester tester, Widget page) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  // Read the content assets with real I/O first. Once they are in the bundle
  // cache the provider resolves within a microtask, which `pump` can drain —
  // otherwise the page sits on its loading spinner, because the fake clock
  // never lets the real asset read finish.
  await tester.runAsync(() async {
    await rootBundle.loadString('assets/data/lessons.json');
    await rootBundle.loadString('assets/data/expositor_classes.json');
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(home: page),
    ),
  );

  // Resolving an id reads the bundled JSON. That is real I/O, which `pump`'s
  // fake clock cannot advance, so the page would sit on its loading spinner
  // forever; `runAsync` gives the load real time to finish. Looping until the
  // spinner clears keeps this independent of how long the read actually
  // takes, which varies with whether an earlier test warmed the asset cache.
  for (var attempt = 0; attempt < 25; attempt++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) return;
  }
}

void main() {
  testWidgets('a lesson resolves from its id alone', (tester) async {
    await _pumpDetail(tester, const LessonDetailPage(lessonId: '2025-03-03'));

    // The date now sits under the title, where the readers put their context
    // line, instead of as a "Fecha:" row in the body.
    expect(find.text('03 marzo 2025'), findsOneWidget);
    expect(find.byType(MissingContent), findsNothing);
  });

  // The app bar carries the app's name on every screen; the lesson's own
  // title moved into the body, where it can wrap instead of being clipped.
  testWidgets('a lesson names the app in the bar and itself in the body',
      (tester) async {
    await _pumpDetail(tester, const LessonDetailPage(lessonId: '2025-03-03'));

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Vivo Manantial')),
      findsOneWidget,
    );
    expect(tester.widget<AppBar>(find.byType(AppBar)).actions, isNull,
        reason: 'guardar y compartir viven en la barra de lectura, no en el app bar');
    expect(find.text('TEMARIO'), findsOneWidget);
  });

  testWidgets('an unknown lesson id explains itself instead of crashing',
      (tester) async {
    await _pumpDetail(tester, const LessonDetailPage(lessonId: 'no-existe'));

    expect(find.byType(MissingContent), findsOneWidget);
    expect(find.text('Lección no disponible'), findsOneWidget);
  });

  // The curriculum copied over from the published site carries a central
  // truth on lessons; the 2025 entries predate it and must still render.
  testWidgets('a lesson shows its central truth when the entry has one',
      (tester) async {
    await _pumpDetail(tester, const LessonDetailPage(lessonId: '2026-06-01'));

    expect(find.text('01 junio 2026'), findsOneWidget);
    expect(find.text('VERDAD CENTRAL'), findsOneWidget);
    expect(
      find.text('Motivos que llevan a la destrucción del matrimonio.'),
      findsOneWidget,
    );
  });

  // Titles are copied from the published site verbatim; an earlier pass
  // upper-cased them, which silently undid the copy.
  testWidgets('a copied lesson keeps the casing the site publishes', (tester) async {
    await _pumpDetail(tester, const LessonDetailPage(lessonId: '2026-02-02'));

    expect(find.text('Ser Hospedador Trae Bendición'), findsWidgets);
  });

  testWidgets('a lesson without a central truth omits the line', (tester) async {
    await _pumpDetail(tester, const LessonDetailPage(lessonId: '2025-03-03'));

    expect(find.text('VERDAD CENTRAL'), findsNothing);
  });

  testWidgets('an Expositor class resolves from its id alone', (tester) async {
    await _pumpDetail(tester, const ExpositorDetailPage(classId: '2025-01-05'));

    expect(find.text('05 enero 2025'), findsOneWidget);
    expect(find.text('EXPOSITOR'), findsOneWidget);
    expect(find.byType(MissingContent), findsNothing);
  });

  testWidgets('an unknown class id explains itself instead of crashing',
      (tester) async {
    await _pumpDetail(tester, const ExpositorDetailPage(classId: 'no-existe'));

    expect(find.byType(MissingContent), findsOneWidget);
    expect(find.text('Clase no disponible'), findsOneWidget);
  });
}
