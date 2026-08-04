import '../entities/daily_verse.dart';

abstract class DailyVerseRepository {
  /// Returns the full year-round rotation of verses.
  Future<List<DailyVerse>> getAll();
}
