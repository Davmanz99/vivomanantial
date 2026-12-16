import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vivo_manantial/features/hymnal/domain/entities/hymn.dart';
import 'package:vivo_manantial/features/hymnal/domain/hymn_search.dart';

void main() {
  late HymnSearch search;

  setUpAll(() {
    final raw = jsonDecode(File('assets/data/hymns.json').readAsStringSync()) as List<dynamic>;
    search = HymnSearch([
      for (final json in raw.cast<Map<String, dynamic>>())
        Hymn(
          number: json['number'] as int,
          title: json['title'] as String,
          verses: (json['verses'] as List<dynamic>).cast<String>(),
        ),
    ]);
  });

  test('an empty query lists the whole hymnal', () {
    expect(search.search('  ').length, search.length);
  });

  test('a number finds hymns by number only, not stanza numbers', () {
    final results = search.search('1');
    expect(results, isNotEmpty);
    expect(results.every((r) => r.hymn.number.toString().startsWith('1')), isTrue);
  });

  test('a phrase from the lyrics finds the hymn, ignoring case and accents', () {
    final results = search.search('padre santo, CARINOSO');
    expect(results.first.hymn.number, 1);
    expect(results.first.matchedLine, 'Padre santo, cariñoso,');
  });

  test('a phrase across a line break still matches', () {
    final results = search.search('adorable creador padre santo');
    expect(results.map((r) => r.hymn.number), contains(1));
    expect(results.firstWhere((r) => r.hymn.number == 1).matchedLine, contains(' / '));
  });

  test('words remembered out of order still find the hymn', () {
    final results = search.search('carinoso creador');
    expect(results.map((r) => r.hymn.number), contains(1));
  });

  test('a title match ranks above lyrics matches', () {
    final title = search.search('').first.hymn.title;
    final results = search.search(title);
    expect(results.first.matchedLine, isNull);
  });

  test('nonsense finds nothing', () {
    expect(search.search('zzqx wvut'), isEmpty);
  });
}
