import '../../domain/bible_books.dart';
import '../../domain/entities/bible_verse.dart';
import '../../domain/repositories/bible_repository.dart';
import '../../domain/verse_search.dart';
import '../datasources/bible_local_data_source.dart';

class BibleRepositoryImpl implements BibleRepository {
  BibleRepositoryImpl(this._dataSource);

  final BibleLocalDataSource _dataSource;

  @override
  Future<List<BibleVerse>> getVerses(String book, {int? chapter}) async {
    final lines = await _dataSource.loadBookVerses(book, chapter: chapter);
    return lines
        .map((line) => BibleVerse(
              book: book,
              chapter: line.chapter,
              number: line.number,
              text: line.text,
            ))
        .toList();
  }

  @override
  Future<VerseSearchIndex> buildSearchIndex() async {
    final entries = <IndexedVerse>[];

    // One book at a time, awaiting each read, so the work lands as 66 small
    // pieces with the event loop free in between rather than as one block
    // long enough to freeze the spinner that is covering it.
    for (final book in bibleBooks) {
      final verses = await getVerses(book);
      entries.addAll(indexBookVerses(verses, firstPosition: entries.length));
      await _dataSource.evictBook(book);
    }

    return VerseSearchIndex(List.unmodifiable(entries));
  }
}
