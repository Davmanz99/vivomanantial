import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../core/errors/app_exceptions.dart';
import '../domain/study_resources.dart';

/// How many articles share a file, as `tool/build_study_assets.py` splits them.
const dictionaryShardSize = 100;

/// Reads the study resources bundled with the web and Windows builds.
///
/// [_read] is a parameter because those assets are left out of the phone builds,
/// so a test has to take them from disk instead of the bundle.
class StudyRepository {
  StudyRepository([Future<String> Function(String path)? read]) : _read = read ?? _readBundle;

  final Future<String> Function(String path) _read;

  static Future<String> _readBundle(String path) => rootBundle.loadString(path, cache: false);

  Future<T> _load<T>(String path) async {
    final asset = 'assets/estudio/$path';
    final String raw;
    try {
      raw = await _read(asset);
    } catch (error) {
      throw AssetLoadException(asset, error);
    }
    try {
      return jsonDecode(raw) as T;
    } catch (error) {
      throw ContentParseException(asset, error);
    }
  }

  static String _file(int book) => '${book.toString().padLeft(2, '0')}.json';

  Future<BookNotes> notesOf(int book) async {
    final json = await _load<Map<String, dynamic>>('notas/${_file(book)}');
    List<StudyNote> notes(String key, NoteSource source) => [
          for (final note in json[key] as List) StudyNote.fromJson(source, note as List),
        ];
    return BookNotes(
      tyndale: notes('t', NoteSource.tyndale),
      biblica: notes('b', NoteSource.biblica),
    );
  }

  Future<BookIntro> introOf(int book) async {
    final json = await _load<Map<String, dynamic>>('intro/${_file(book)}');
    return (tyndale: json['t'] as String, biblica: json['b'] as String);
  }

  Future<List<DictionaryEntry>> dictionaryIndex() async {
    final json = await _load<List<dynamic>>('dic/index.json');
    return [
      for (final entry in json.cast<List<dynamic>>())
        (id: entry[0] as String, title: entry[1] as String),
    ];
  }

  /// The article at [position] of the index, whose id is [id].
  Future<String> article(int position, String id) async {
    final shard = position ~/ dictionaryShardSize;
    final json = await _load<Map<String, dynamic>>('dic/$shard.json');
    return json[id] as String;
  }

  /// Article ids by chapter, the ones most about that chapter first.
  Future<Map<int, List<String>>> articlesOf(int book) async {
    final json = await _load<Map<String, dynamic>>('dic/capitulos/${_file(book)}');
    return {
      for (final MapEntry(:key, :value) in json.entries)
        int.parse(key): (value as List).cast<String>(),
    };
  }

  Future<BibleAtlas> atlas() async =>
      BibleAtlas.fromJson(await _load<Map<String, dynamic>>('lugares.json'));

  /// Cross-references by "chapter:verse", the most voted first.
  Future<Map<String, List<CrossReference>>> referencesOf(int book) async {
    final json = await _load<Map<String, dynamic>>('ref/${_file(book)}');
    return {
      for (final MapEntry(:key, :value) in json.entries)
        key: [
          for (final target in (value as List).cast<List<dynamic>>())
            (start: target.first as int, end: target.last as int),
        ],
    };
  }
}
