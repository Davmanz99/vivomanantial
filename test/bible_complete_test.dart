import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/features/bible/data/datasources/bible_local_data_source.dart';
import 'package:vivo_manantial/features/bible/data/repositories/bible_repository_impl.dart';
import 'package:vivo_manantial/features/bible/domain/bible_books.dart';
import 'package:vivo_manantial/features/bible/domain/entities/bible_verse.dart';
import 'package:vivo_manantial/features/presenter/domain/deck_builders.dart';

import 'support_rvr1960_verse_counts.dart';

/// Nothing may be missing from the Bible, the last verse of a chapter least of
/// all: it is the one the room is left waiting for when a psalm is projected.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = BibleRepositoryImpl(BibleLocalDataSource());
  late final Map<String, List<BibleVerse>> bible;

  setUpAll(() async {
    bible = {for (final book in bibleBooks) book: await repository.getVerses(book)};
  });

  List<BibleVerse> chapterOf(String book, int chapter) =>
      bible[book]!.where((verse) => verse.chapter == chapter).toList();

  test('the 66 books are there, with every chapter', () {
    expect(bibleBooks.toSet(), hasLength(66));
    expect(rvr1960VerseCounts.keys, bibleBooks);
    for (final book in bibleBooks) {
      expect(chapterCountOf(book), rvr1960VerseCounts[book]!.length, reason: book);
    }
  });

  test('every chapter has all its verses, in order', () {
    final problems = <String>[];
    rvr1960VerseCounts.forEach((book, counts) {
      for (var chapter = 1; chapter <= counts.length; chapter++) {
        final numbers = [for (final verse in chapterOf(book, chapter)) verse.number];
        final expected = [for (var n = 1; n <= counts[chapter - 1]; n++) n];
        if (numbers.join(',') != expected.join(',')) {
          problems.add('$book $chapter: tiene ${numbers.length}, deben ser ${expected.length}');
        }
      }
    });
    expect(problems, isEmpty);
  });

  // Verses that were cut off where a heading or a line break fell inside them.
  // The count was right, so only their last words give it away.
  test('the verses that were cut short are whole', () {
    const endings = {
      ('Génesis', 33, 11): 'Esaú lo tomó.',
      ('Génesis', 33, 12): 'yo iré delante de ti.',
      ('Números', 21, 18): 'vinieron a Matana,',
      ('Nehemías', 7, 73): 'estaban en sus ciudades;',
      ('Salmos', 62, 12): 'conforme a su obra.',
      ('Jeremías', 3, 25): 'la voz de Jehová nuestro Dios.',
      ('Ezequiel', 14, 23): 'dice Jehová el Señor.',
      ('Juan', 12, 36): 'se ocultó de ellos.',
    };
    endings.forEach((place, ending) {
      final (book, chapter, number) = place;
      final verse = chapterOf(book, chapter).singleWhere((verse) => verse.number == number);
      expect(verse.text, endsWith(ending), reason: '$book $chapter:$number');
    });
  });

  test('no chapter ends in the middle of a sentence', () {
    // These three do in the printed 1960 text too: the sentence runs on into
    // the next chapter.
    const runOn = {'Nehemías 7:73', 'Juan 7:53', 'Hechos 21:40'};
    final finished = RegExp(r'([.?!)»”]|Selah|Aleluya)$');
    final cut = [
      for (final book in bibleBooks)
        for (var chapter = 1; chapter <= chapterCountOf(book); chapter++)
          if (chapterOf(book, chapter).last case final last
              when !finished.hasMatch(last.text) && !runOn.contains(last.reference))
            '${last.reference}: …${last.text}',
    ];
    expect(cut, isEmpty);
  });

  test('no verse carries leftovers of the file it was typed from', () {
    final junk = RegExp(r'[\\{}=<>#_]|/n|\.[a-záéíóúñ]|\s[.,;:]');
    final dirty = [
      for (final verses in bible.values)
        for (final verse in verses)
          if (verse.text.isEmpty || junk.hasMatch(verse.text)) verse.reference,
    ];
    expect(dirty, isEmpty);
  });

  test('projecting any chapter ends on its last verse', () {
    for (final MapEntry(key: book, value: counts) in rvr1960VerseCounts.entries) {
      for (var chapter = 1; chapter <= counts.length; chapter++) {
        final deck = passageDeck('$book $chapter', chapterOf(book, chapter));
        final last = counts[chapter - 1];
        // The title screen, then one per verse.
        expect(deck.slides, hasLength(last + 1), reason: deck.title);
        expect(deck.slides.last.label, '$book $chapter:$last');
        expect(deck.slides.last.text, chapterOf(book, chapter).last.text);
      }
    }
  });
}
