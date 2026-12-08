import '../entities/chapter_mark.dart';

/// The reader's chapter marks: always on the device, and in their account
/// too when they are signed in.
///
/// The device copy is the one the app reads from, synchronously, so marking
/// a chapter never waits on the network and works the same offline. The
/// account copy is brought in line in the background.
abstract class ReadingProgressRepository {
  Map<String, ChapterMark> load();

  Future<void> save(Map<String, ChapterMark> marks);

  /// Whether this build can reach an account at all.
  bool get canSync;

  /// Every mark stored in [userId]'s account.
  Future<List<ChapterMark>> fetchRemote(String userId);

  /// Writes [marks] into [userId]'s account, replacing what is there for
  /// those chapters.
  Future<void> pushRemote(String userId, Iterable<ChapterMark> marks);
}
