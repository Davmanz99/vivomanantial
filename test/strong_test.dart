import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/core/utils/text_normalizer.dart';
import 'package:vivo_manantial/features/bible/data/datasources/bible_local_data_source.dart';
import 'package:vivo_manantial/features/bible/data/repositories/bible_repository_impl.dart';
import 'package:vivo_manantial/features/bible/domain/bible_books.dart';
import 'package:vivo_manantial/features/strong/data/datasources/strong_local_data_source.dart';
import 'package:vivo_manantial/features/strong/data/repositories/strong_repository_impl.dart';
import 'package:vivo_manantial/features/strong/domain/strong_code.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final repository = StrongRepositoryImpl(StrongLocalDataSource());

  group('códigos', () {
    test('acepta las formas en que se escriben', () {
      expect(normalizeStrongCode('H430'), 'H430');
      expect(normalizeStrongCode('h430'), 'H430');
      expect(normalizeStrongCode('H0430'), 'H430');
      expect(normalizeStrongCode(' g26 '), 'G26');
    });

    test('rechaza lo que no es un número de Strong', () {
      expect(normalizeStrongCode('amor'), isNull);
      expect(normalizeStrongCode('430'), isNull);
      expect(normalizeStrongCode('H0'), isNull);
      expect(normalizeStrongCode(''), isNull);
    });
  });

  // The Dart shard rule and the one in `tool/build_strong_assets.py` have to
  // agree: a mismatch doesn't fail loudly, it just makes part of the
  // dictionary unreachable.
  test('cada código vive en el fragmento que el código dice', () async {
    for (final code in ['H1', 'H430', 'H8674', 'G1', 'G26', 'G3056', 'G5624']) {
      final raw = await rootBundle.loadString('assets/strong/dict/${strongShardOf(code)}.json');
      final shard = json.decode(raw) as Map<String, dynamic>;

      expect(shard.containsKey(code), isTrue, reason: '$code no está en su fragmento');
    }
  });

  test('una entrada trae palabra, transliteración y acepciones', () async {
    final entry = await repository.getEntry('H430');

    expect(entry, isNotNull);
    expect(entry!.lemma, 'אֱלֹהִים');
    expect(entry.transliteration, 'elojím');
    expect(entry.isHebrew, isTrue);
    expect(entry.renderingList, contains('Dios (dioses)'));
    // The cross-references inside a definition are what the entry screen
    // turns into links, so they have to survive the conversion.
    expect(entry.definition, contains('[[H433]]'));
  });

  test('un número que el diccionario no define no revienta', () async {
    expect(await repository.getEntry('G11537'), isNull);
    expect(await repository.getEntry('no-es-un-código'), isNull);
  });

  test('un versículo trae sus frases etiquetadas en orden', () async {
    final verse = await repository.getVerse(book: 'Génesis', chapter: 1, verse: 1);

    expect(verse, isNotNull);
    expect(verse!.reference, 'Génesis 1:1');

    final tagged = verse.taggedWords;
    expect(tagged.map((word) => word.code).toList(),
        ['H7225', 'H1254', 'H430', 'H8064', 'H776']);
    expect(tagged.first.text, 'En el principio');
  });

  // The whole point of moving the tagging onto the 1960: the reader has to
  // see their own Bible, not a nineteenth-century revision of it. The build
  // script asserts this for all 31,076 verses; this is the app's own check
  // that nothing is lost between the file and the parsed verse.
  test('el texto etiquetado reconstruye el versículo del lector', () async {
    final bible = BibleRepositoryImpl(BibleLocalDataSource());

    for (final book in ['Génesis', 'Salmos', 'Isaías', 'Juan', 'Apocalipsis']) {
      final verses = await bible.getVerses(book);

      for (final verse in verses.take(120)) {
        final tagged = await repository.getVerse(
          book: book,
          chapter: verse.chapter,
          verse: verse.number,
        );
        if (tagged == null) continue;

        expect(
          tagged.text,
          verse.text,
          reason: '${verse.reference} no coincide con el texto del lector',
        );
      }
    }
  });

  // Psalms carry line breaks inside a verse, which the file has to escape to
  // keep one verse on one line — and unescape on the way back.
  test('un versículo con salto de línea conserva el salto', () async {
    final verse = await repository.getVerse(book: 'Salmos', chapter: 119, verse: 105);

    expect(verse, isNotNull);
    expect(verse!.text, contains('\n'));
    expect(verse.text, isNot(contains('/n')));
    expect(verse.taggedWords.first.text, 'Lámpara');
  });

  test('el griego se lee igual que el hebreo', () async {
    final verse = await repository.getVerse(book: 'Juan', chapter: 1, verse: 1);

    expect(verse, isNotNull);
    expect(verse!.taggedWords.map((word) => word.code), contains('G3056'));
  });

  test('un versículo que la edición de 1909 no numera igual devuelve nulo', () async {
    expect(await repository.getVerse(book: 'Génesis', chapter: 1, verse: 999), isNull);
  });

  // The word study is reachable from any verse of any book, so a book with no
  // tagged file would be a dead end the reader only finds by tapping.
  test('los 66 libros tienen texto etiquetado', () async {
    for (final book in bibleBooks) {
      final raw = await rootBundle.loadString(
        'assets/strong/libros/${slugify(book)}.txt',
        cache: false,
      );
      expect(raw, isNotEmpty, reason: '$book quedó vacío');
    }
  });

  test('el índice de búsqueda cubre el diccionario entero', () async {
    final index = await repository.getIndex();

    expect(index.length, 14197);
    expect(index.every((entry) => entry.code.isNotEmpty), isTrue);

    final amor = index.firstWhere((entry) => entry.code == 'G26');
    expect(amor.transliteration, 'agápe');
    expect(amor.gloss, contains('amor'));
  });
}
