import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/core/utils/bible_verse_parser.dart';
import 'package:vivo_manantial/core/utils/text_normalizer.dart';
import 'package:vivo_manantial/features/bible/domain/bible_books.dart';
import 'package:vivo_manantial/features/bible/domain/bible_reference_parser.dart';
import 'package:vivo_manantial/features/games/data/datasources/game_content_local_data_source.dart';
import 'package:vivo_manantial/features/games/domain/entities/rosco_round.dart';
import 'package:vivo_manantial/features/games/domain/entities/verse_gap.dart';

/// Reads a verse straight from the bundled Bible text, so the content checks
/// below compare the games against the very text the app ships.
Future<String?> _verseText(String citation) async {
  final parsed = parseVerseCitation(citation);
  if (parsed == null) return null;

  final raw = await rootBundle.loadString('assets/libros/${slugify(parsed.book)}.txt');
  for (final line in parseBibleVerseLines(raw, chapter: parsed.chapter)) {
    if (line.number == parsed.verse) return line.text;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final dataSource = GameContentLocalDataSource();

  group('banco de preguntas', () {
    test('todo se lee sin descartar entradas', () async {
      // The loader silently drops malformed records, which is right at
      // runtime and wrong in a test: these counts are what makes a typo in
      // the JSON fail here instead of quietly shrinking a game.
      expect((await dataSource.loadQuizQuestions()).length, 126);
      expect((await dataSource.loadTrueFalseStatements()).length, 48);
      expect((await dataSource.loadVerseGaps()).length, 36);
      expect((await dataSource.loadRoscoRounds()).length, 2);
    });

    test('los identificadores no se repiten', () async {
      final ids = [
        for (final question in await dataSource.loadQuizQuestions()) question.id,
        for (final statement in await dataSource.loadTrueFalseStatements()) statement.id,
        for (final gap in await dataSource.loadVerseGaps()) gap.id,
      ];
      expect(ids.toSet().length, ids.length);
    });

    test('cada pregunta ofrece cuatro opciones distintas', () async {
      for (final question in await dataSource.loadQuizQuestions()) {
        expect(question.options.length, 4, reason: question.id);
        expect(question.options.toSet().length, 4, reason: '${question.id}: opciones repetidas');
        expect(question.options, contains(question.answer), reason: question.id);
      }
    });
  });

  // The whole point of the games is that the answer is anchored to scripture.
  // A citation that doesn't resolve would show an explanation with no verse
  // under it — the one thing this feature must never do.
  group('cada referencia existe en la Biblia del proyecto', () {
    test('preguntas de trivia', () async {
      for (final question in await dataSource.loadQuizQuestions()) {
        final reference = question.reference;
        if (reference == null) continue;
        expect(await _verseText(reference), isNotNull, reason: '${question.id}: $reference');
      }
    });

    test('verdadero o falso', () async {
      for (final statement in await dataSource.loadTrueFalseStatements()) {
        final reference = statement.reference;
        expect(reference, isNotNull, reason: '${statement.id} sin referencia');
        expect(await _verseText(reference!), isNotNull, reason: '${statement.id}: $reference');
      }
    });

    test('rosco', () async {
      for (final round in await dataSource.loadRoscoRounds()) {
        for (final item in round.items) {
          final reference = item.reference;
          if (reference == null) continue;
          expect(
            await _verseText(reference),
            isNotNull,
            reason: '${round.id} ${item.letter}: $reference',
          );
        }
      }
    });
  });

  group('versículos con hueco', () {
    test('la palabra que falta está en el versículo', () async {
      for (final gap in await dataSource.loadVerseGaps()) {
        final text = await _verseText(gap.reference);
        expect(text, isNotNull, reason: '${gap.id}: ${gap.reference} no existe');

        // Goes through `maskVerse` rather than a plain `contains` so the test
        // exercises the same matching the game does: a word that only appears
        // as part of another one must not count.
        expect(
          maskVerse(text!, gap.blank),
          isNotNull,
          reason: '${gap.id}: "${gap.blank}" no aparece en ${gap.reference}',
        );
      }
    });

    test('las cuatro opciones son distintas', () async {
      for (final gap in await dataSource.loadVerseGaps()) {
        final options = [gap.blank, ...gap.distractors];
        expect(options.length, 4, reason: gap.id);
        expect(
          options.map((option) => removeDiacritics(option).toLowerCase()).toSet().length,
          4,
          reason: '${gap.id}: opciones repetidas',
        );
      }
    });
  });

  group('rosco', () {
    test('cada respuesta encaja con su letra', () async {
      for (final round in await dataSource.loadRoscoRounds()) {
        for (final item in round.items) {
          final answer = removeDiacritics(item.answer).toLowerCase();
          final letter = removeDiacritics(item.letter).toLowerCase();

          switch (item.mode) {
            case RoscoClueMode.starts:
              expect(answer.startsWith(letter), isTrue,
                  reason: '${round.id} ${item.letter}: "${item.answer}"');
            case RoscoClueMode.contains:
              expect(item.answer.toLowerCase().contains(item.letter.toLowerCase()), isTrue,
                  reason: '${round.id} ${item.letter}: "${item.answer}"');
          }
        }
      }
    });

    test('no se repite ninguna letra dentro de un rosco', () async {
      for (final round in await dataSource.loadRoscoRounds()) {
        final letters = round.items.map((item) => item.letter).toList();
        expect(letters.toSet().length, letters.length, reason: round.id);
      }
    });
  });

  test('los libros citados son libros reales', () async {
    final references = [
      for (final question in await dataSource.loadQuizQuestions())
        if (question.reference != null) question.reference!,
      for (final statement in await dataSource.loadTrueFalseStatements())
        if (statement.reference != null) statement.reference!,
      for (final gap in await dataSource.loadVerseGaps()) gap.reference,
    ];

    for (final reference in references) {
      final parsed = parseVerseCitation(reference);
      expect(parsed, isNotNull, reason: 'no se pudo interpretar "$reference"');
      expect(bibleBooks, contains(parsed!.book), reason: reference);
      expect(parsed.chapter, lessThanOrEqualTo(chapterCountOf(parsed.book)), reason: reference);
    }
  });
}
