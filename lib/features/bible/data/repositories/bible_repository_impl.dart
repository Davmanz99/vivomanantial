import '../../domain/entities/bible_verse.dart';
import '../../domain/repositories/bible_repository.dart';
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
}
