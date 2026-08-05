import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/bible/presentation/providers/bible_providers.dart';
import 'package:vivo_manantial/features/expositor/domain/entities/expositor_class.dart';
import 'package:vivo_manantial/features/expositor/presentation/pages/expositor_detail_page.dart';
import 'package:vivo_manantial/features/lessons/domain/entities/lesson.dart';
import 'package:vivo_manantial/features/lessons/presentation/pages/lesson_detail_page.dart';
import 'package:vivo_manantial/features/notes/presentation/providers/notes_providers.dart';
import 'package:vivo_manantial/features/notes/presentation/widgets/notes_section.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/shared/widgets/reader_chrome.dart';

/// Deliberately the same date-derived id for both, because that is what the
/// curriculum produces: the two notes must still stay apart.
const _id = '2026-03-01';

const _lesson = Lesson(
  id: _id,
  title: 'La oración del justo',
  reference: 'Santiago 5:16',
  date: '01 marzo 2026',
  points: ['Orar sin cesar'],
);

const _expositorClass = ExpositorClass(
  id: _id,
  title: 'El temor de Jehová',
  date: '01 marzo 2026',
  classReading: 'Proverbios 1:1-7',
  goldenText: 'Proverbios 1:7',
  centralTruth: 'El principio de la sabiduría.',
  points: ['La sabiduría empieza en el temor de Dios'],
);

/// Both detail screens are pumped with the content already in hand, so these
/// tests exercise the apuntes rather than the asset loading covered elsewhere.
Future<ProviderContainer> _pump(WidgetTester tester, Widget page) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );

  // A screen tall enough to hold the whole lesson — title, facts, points and
  // the apuntes below them — so these tests can tap the editor's controls
  // without scrolling first. The default 800x600 test surface is shorter than
  // any phone the app runs on.
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: page),
    ),
  );

  return container;
}

Future<ProviderContainer> _pumpLesson(WidgetTester tester) {
  return _pump(tester, const LessonDetailPage(lessonId: _id, initialLesson: _lesson));
}

/// The size the apuntes are actually rendered at.
double _editorFontSize(WidgetTester tester) {
  return tester.widget<TextField>(find.byType(TextField)).style!.fontSize!;
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.tap(find.widgetWithIcon(IconButton, Icons.save_outlined));
  await tester.pump();
}

/// The apuntes' own strip, told apart from the lesson's toolbar at the top of
/// the screen — both are [ReaderToolbar]s now that saving and sharing look the
/// same everywhere.
Finder _notesToolbar() => find.descendant(
      of: find.byType(NotesSection),
      matching: find.byType(ReaderToolbar),
    );

void main() {
  group('the apuntes carry the reader chrome', () {
    testWidgets('a lesson offers an editor with the reader toolbar', (tester) async {
      final container = await _pumpLesson(tester);
      addTearDown(container.dispose);

      expect(find.byType(NotesSection), findsOneWidget);
      expect(_notesToolbar(), findsOneWidget);

      // Saving and sharing live in that toolbar, the way the hymn reader
      // arranges them. Resizing is the lesson's own toolbar at the top of the
      // screen, which sizes the apuntes along with everything else.
      expect(find.descendant(of: _notesToolbar(), matching: find.byIcon(Icons.share_outlined)),
          findsOneWidget);
      expect(find.descendant(of: _notesToolbar(), matching: find.byIcon(Icons.text_increase)),
          findsNothing);
      expect(find.byIcon(Icons.text_increase), findsOneWidget);
      expect(find.byIcon(Icons.text_decrease), findsOneWidget);
    });

    testWidgets('an Expositor class offers the same editor', (tester) async {
      final container = await _pump(
        tester,
        ExpositorDetailPage(classId: _expositorClass.id, initialClass: _expositorClass),
      );
      addTearDown(container.dispose);

      expect(find.byType(NotesSection), findsOneWidget);
      expect(_notesToolbar(), findsOneWidget);
    });

    testWidgets('the text grows with the size shared by the Bible and the hymnal',
        (tester) async {
      final container = await _pumpLesson(tester);
      addTearDown(container.dispose);

      final before = _editorFontSize(tester);
      await tester.tap(find.byIcon(Icons.text_increase));
      await tester.pump();

      expect(_editorFontSize(tester), greaterThan(before));
      // The same provider the readers use, so the size holds across screens.
      expect(_editorFontSize(tester), container.read(readerFontSizeProvider));
    });
  });

  group('writing apuntes', () {
    testWidgets('saving keeps them under the lesson', (tester) async {
      final container = await _pumpLesson(tester);
      addTearDown(container.dispose);

      await _type(tester, 'Repasar Santiago 5 con el grupo');
      await _tapSave(tester);

      expect(
        container.read(noteProvider('lesson#${_lesson.id}'))?.text,
        'Repasar Santiago 5 con el grupo',
      );
      expect(find.text('Apuntes guardados'), findsOneWidget);
    });

    testWidgets('a saved note is there again when the lesson is reopened',
        (tester) async {
      final container = await _pumpLesson(tester);
      addTearDown(container.dispose);

      await _type(tester, 'Versículo clave: v.16');
      await _tapSave(tester);

      // Rebuild the screen from scratch, as reopening it from the list does.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SizedBox()),
        ),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: LessonDetailPage(lessonId: _id, initialLesson: _lesson),
          ),
        ),
      );

      expect(find.text('Versículo clave: v.16'), findsOneWidget);
    });

    testWidgets('leaving without saving still keeps what was typed', (tester) async {
      final container = await _pumpLesson(tester);
      addTearDown(container.dispose);

      await _type(tester, 'Apunte a medio escribir');

      // Going back is one reflex gesture; it must not throw the note away.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SizedBox()),
        ),
      );
      // The write is deferred off the dispose pass, so let the microtask run.
      await tester.pump();

      expect(container.read(noteProvider('lesson#${_lesson.id}'))?.text,
          'Apunte a medio escribir');
    });

    testWidgets('clearing the editor and saving removes the note', (tester) async {
      final container = await _pumpLesson(tester);
      addTearDown(container.dispose);

      await _type(tester, 'Un apunte');
      await _tapSave(tester);
      await _type(tester, '   ');
      await _tapSave(tester);

      expect(container.read(noteProvider('lesson#${_lesson.id}')), isNull);
      expect(find.text('Apuntes eliminados'), findsOneWidget);
    });

    testWidgets('a lesson and an Expositor class of the same date keep separate notes',
        (tester) async {
      final container = await _pumpLesson(tester);
      addTearDown(container.dispose);

      await _type(tester, 'Nota del temario');
      await _tapSave(tester);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: ExpositorDetailPage(
              classId: _expositorClass.id,
              initialClass: _expositorClass,
            ),
          ),
        ),
      );
      await tester.pump();

      // The Expositor class shares the lesson's date-derived id, so only the
      // type prefix keeps the two notes apart.
      expect(find.text('Nota del temario'), findsNothing);
      expect(container.read(noteProvider('expositor#${_expositorClass.id}')), isNull);
      expect(container.read(noteProvider('lesson#${_lesson.id}'))?.text, 'Nota del temario');
    });
  });
}
