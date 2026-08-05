import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/bible/domain/entities/bible_verse.dart';
import 'package:vivo_manantial/features/bible/domain/repositories/bible_repository.dart';
import 'package:vivo_manantial/features/bible/domain/verse_search.dart';
import 'package:vivo_manantial/features/bible/presentation/providers/bible_providers.dart';
import 'package:vivo_manantial/features/games/domain/entities/answer_review.dart';
import 'package:vivo_manantial/features/games/domain/entities/game_mode.dart';
import 'package:vivo_manantial/features/games/presentation/widgets/game_summary_view.dart';
import 'package:vivo_manantial/features/games/presentation/widgets/verse_learning_panel.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

/// Stands in for the bundled Bible.
///
/// Reading the real asset files here isn't an option: `testWidgets` runs in a
/// fake-async zone where the asset channel never completes, so the panel's
/// spinner would turn until `pumpAndSettle` gave up. That costs nothing in
/// coverage — `games_content_test.dart` already checks every citation in the
/// question banks against the actual bundled text. What's left to prove is
/// the wiring: that a citation reaches the reader and comes back as a verse
/// on screen.
class _FakeBibleRepository implements BibleRepository {
  static const _verses = [
    BibleVerse(
      book: 'Juan',
      chapter: 3,
      number: 16,
      text: 'Porque de tal manera amó Dios al mundo, que ha dado a su Hijo unigénito, '
          'para que todo aquel que en él cree, no se pierda, mas tenga vida eterna.',
    ),
    BibleVerse(
      book: 'Génesis',
      chapter: 6,
      number: 14,
      text: 'Hazte un arca de madera de gofer; harás aposentos en el arca, '
          'y la calafatearás con brea por dentro y por fuera.',
    ),
    BibleVerse(
      book: 'Mateo',
      chapter: 26,
      number: 75,
      text: 'Entonces Pedro se acordó de las palabras de Jesús, que le había dicho: '
          'Antes que cante el gallo, me negarás tres veces. Y saliendo fuera, lloró amargamente.',
    ),
  ];

  @override
  Future<List<BibleVerse>> getVerses(String book, {int? chapter}) async {
    return _verses
        .where((verse) => verse.book == book && (chapter == null || verse.chapter == chapter))
        .toList();
  }

  /// Nothing here goes near the word search; `bible_search_test.dart` covers
  /// it against a real index.
  @override
  Future<VerseSearchIndex> buildSearchIndex() async {
    return VerseSearchIndex(indexBookVerses(_verses, firstPosition: 0));
  }
}

Future<Widget> wrap(Widget child) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      bibleRepositoryProvider.overrideWithValue(_FakeBibleRepository()),
    ],
    // No scroll wrapper: the summary is a `ListView` of its own, and nesting
    // it inside one would fail on an unbounded height rather than on anything
    // the widget actually does wrong.
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a citation is resolved to the verse and offers the reader', (tester) async {
    await tester.pumpWidget(await wrap(
      const VerseLearningPanel(
        reference: 'Juan 3:16',
        explanation: 'De tal manera amó Dios al mundo.',
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('De tal manera amó Dios al mundo.'), findsOneWidget);
    expect(find.text('Juan 3:16'), findsOneWidget);
    expect(find.textContaining('que ha dado a su Hijo unigénito'), findsOneWidget);
    expect(find.text('Abrir en la Biblia'), findsOneWidget);
  });

  testWidgets('an unresolvable citation degrades to just the explanation', (tester) async {
    await tester.pumpWidget(await wrap(
      const VerseLearningPanel(
        reference: 'Libro Inventado 4:5',
        explanation: 'La explicación sigue estando.',
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('La explicación sigue estando.'), findsOneWidget);
    expect(find.text('Abrir en la Biblia'), findsNothing);
  });

  testWidgets('the summary opens the questions that were missed', (tester) async {
    await tester.pumpWidget(await wrap(
      GameSummaryView(
        mode: GameMode.trivia,
        summary: const GameSummary(
          score: 450,
          correct: 1,
          answered: 2,
          total: 2,
          reviews: [
            AnswerReview(
              prompt: '¿Quién construyó el arca?',
              correctAnswer: 'Noé',
              givenAnswer: 'Noé',
              isCorrect: true,
              explanation: 'Dios mandó a Noé hacer un arca de madera de gofer.',
              reference: 'Génesis 6:14',
            ),
            AnswerReview(
              prompt: '¿Quién negó tres veces a Jesús?',
              correctAnswer: 'Pedro',
              givenAnswer: 'Judas',
              isCorrect: false,
              explanation: 'Al cantar el gallo, Pedro recordó las palabras de Jesús.',
              reference: 'Mateo 26:75',
            ),
          ],
        ),
        onPlayAgain: () {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('450'), findsOneWidget);
    expect(find.text('1 de 2'), findsOneWidget);

    // What was missed opens by itself — that is the half worth studying…
    expect(find.textContaining('Antes que cante el gallo'), findsOneWidget);
    // …and what was right waits until it's asked for.
    expect(find.textContaining('Hazte un arca de madera de gofer'), findsNothing);

    await tester.tap(find.text('¿Quién construyó el arca?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hazte un arca de madera de gofer'), findsOneWidget);
  });
}
