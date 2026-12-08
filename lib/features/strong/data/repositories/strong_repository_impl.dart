import 'dart:convert';

import '../../../../core/errors/app_exceptions.dart';
import '../../domain/entities/strong_entry.dart';
import '../../domain/entities/strong_index_entry.dart';
import '../../domain/entities/tagged_verse.dart';
import '../../domain/repositories/strong_repository.dart';
import '../../domain/strong_code.dart';
import '../datasources/strong_local_data_source.dart';

/// Marks a tagged phrase inside a verse line: `Dios~H430`. Neither this nor
/// the tab between segments occurs anywhere in the Bible text, which the
/// build script verifies before writing a single file.
const _codeMarker = '~';
const _segmentSeparator = '\t';

/// The reader's own marker for a line break inside a verse, used here for the
/// same reason: a verse has to stay on one line of the file.
const _lineBreak = '/n';

/// The index is a different file with a different shape — four fixed columns
/// of its own, none of which is scripture — so it keeps its own separator
/// rather than following whatever the verse files need.
const _indexSeparator = '|';

class StrongRepositoryImpl implements StrongRepository {
  StrongRepositoryImpl(this._dataSource);

  final StrongLocalDataSource _dataSource;

  /// Parsed shards, kept for the life of the app. Following the cross
  /// references inside a definition walks between numbers all day; re-reading
  /// and re-decoding a 90 KB file for each hop would be felt.
  final Map<String, Map<String, dynamic>> _shards = {};

  /// The verse lines of the book last asked about, keyed "chapter:verse".
  ///
  /// Only one book at a time: a reader looks up words in the passage they are
  /// in, so the next lookup almost always lands in the same book, and holding
  /// all 66 would pin 7 MB of text no one is reading.
  String? _cachedBook;
  Map<String, String> _cachedLines = const {};

  List<StrongIndexEntry>? _index;

  @override
  Future<StrongEntry?> getEntry(String code) async {
    final canonical = normalizeStrongCode(code);
    if (canonical == null) return null;

    final shard = await _shardFor(canonical);
    final data = shard[canonical];
    if (data == null) return null;

    return StrongEntry(
      code: canonical,
      lemma: data['l'] as String? ?? '',
      transliteration: data['t'] as String? ?? '',
      pronunciation: data['p'] as String? ?? '',
      definition: data['d'] as String?,
      renderings: data['r'] as String?,
    );
  }

  @override
  Future<TaggedVerse?> getVerse({
    required String book,
    required int chapter,
    required int verse,
  }) async {
    final lines = await _linesFor(book);
    final line = lines['$chapter:$verse'];
    if (line == null) return null;

    return TaggedVerse(
      book: book,
      chapter: chapter,
      number: verse,
      words: _parseSegments(line),
    );
  }

  @override
  Future<List<StrongIndexEntry>> getIndex() async {
    final cached = _index;
    if (cached != null) return cached;

    final raw = await _dataSource.loadIndex();
    final entries = <StrongIndexEntry>[];

    for (final line in const LineSplitter().convert(raw)) {
      if (line.isEmpty) continue;
      // Split from the left only: a gloss is free text and may well contain
      // the separator, so it takes everything after the third one.
      final parts = line.split(_indexSeparator);
      if (parts.length < 4) continue;

      entries.add(StrongIndexEntry(
        code: parts[0],
        lemma: parts[1],
        transliteration: parts[2],
        gloss: parts.sublist(3).join(_indexSeparator),
      ));
    }

    return _index = entries;
  }

  Future<Map<String, dynamic>> _shardFor(String code) async {
    final shard = strongShardOf(code);
    final cached = _shards[shard];
    if (cached != null) return cached;

    final String raw;
    try {
      raw = await _dataSource.loadDictionaryShard(shard);
    } on AssetLoadException {
      // Strong's original numbering stops at H8674 and G5624, but the tagged
      // text carries a handful of extended numbers above it — and a link can
      // name anything at all. There is simply no shard that far out, which
      // means no definition, not a broken install. Cached as empty so the
      // next lookup in that range doesn't reach for the file again.
      return _shards[shard] = const {};
    }

    try {
      return _shards[shard] = json.decode(raw) as Map<String, dynamic>;
    } catch (e) {
      throw ContentParseException('assets/strong/dict/$shard.json', e);
    }
  }

  Future<Map<String, String>> _linesFor(String book) async {
    if (_cachedBook == book) return _cachedLines;

    final raw = await _dataSource.loadBook(book);
    final lines = <String, String>{};

    for (final line in const LineSplitter().convert(raw)) {
      final separator = line.indexOf(_segmentSeparator);
      if (separator <= 0) continue;
      lines[line.substring(0, separator)] = line.substring(separator + 1);
    }

    // Assigned together so a failure part-way through can't leave the cache
    // claiming to hold a book it only half read.
    _cachedBook = book;
    return _cachedLines = lines;
  }

  List<StrongWord> _parseSegments(String line) {
    final words = <StrongWord>[];

    for (final segment in line.split(_segmentSeparator)) {
      if (segment.isEmpty) continue;

      final marker = segment.indexOf(_codeMarker);
      if (marker < 0) {
        words.add(StrongWord(_unescape(segment)));
        continue;
      }

      words.add(StrongWord(
        _unescape(segment.substring(0, marker)),
        segment.substring(marker + 1),
      ));
    }

    return words;
  }

  String _unescape(String text) => text.replaceAll(_lineBreak, '\n');
}
