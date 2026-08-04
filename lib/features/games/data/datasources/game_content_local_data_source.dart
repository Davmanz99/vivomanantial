import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/errors/app_exceptions.dart';
import '../../domain/entities/quiz_question.dart';
import '../../domain/entities/rosco_round.dart';
import '../../domain/entities/true_false_statement.dart';
import '../../domain/entities/verse_gap.dart';

const _questionsAsset = 'assets/data/game_questions.json';
const _trueFalseAsset = 'assets/data/game_true_false.json';
const _verseGapsAsset = 'assets/data/game_verse_gaps.json';
const _roscoAsset = 'assets/data/game_rosco.json';

/// Reads the game content from the bundled JSON assets.
///
/// The banks live in `assets/data/` rather than in code because they are
/// editorial content that grows over time — the same reason the lessons, the
/// hymns and the daily verses do.
class GameContentLocalDataSource {
  Future<List<QuizQuestion>> loadQuizQuestions() =>
      _loadList(_questionsAsset, QuizQuestion.tryFromJson);

  Future<List<TrueFalseStatement>> loadTrueFalseStatements() =>
      _loadList(_trueFalseAsset, TrueFalseStatement.tryFromJson);

  Future<List<VerseGap>> loadVerseGaps() => _loadList(_verseGapsAsset, VerseGap.tryFromJson);

  Future<List<RoscoRound>> loadRoscoRounds() => _loadList(_roscoAsset, RoscoRound.tryFromJson);

  /// Loads a JSON array and maps it with [parse], dropping entries that come
  /// back `null` — one malformed record shouldn't take a whole bank down.
  Future<List<T>> _loadList<T>(
    String assetPath,
    T? Function(Map<String, dynamic>) parse,
  ) async {
    final String raw;
    try {
      raw = await rootBundle.loadString(assetPath);
    } catch (e) {
      throw AssetLoadException(assetPath, e);
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (e) {
      throw ContentParseException(assetPath, e);
    }

    if (decoded is! List) {
      throw ContentParseException(assetPath, 'se esperaba una lista');
    }

    final items = <T>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      final parsed = parse(entry);
      if (parsed != null) items.add(parsed);
    }

    if (items.isEmpty) {
      throw ContentParseException(assetPath, 'no se pudo leer ninguna entrada');
    }

    return items;
  }
}
