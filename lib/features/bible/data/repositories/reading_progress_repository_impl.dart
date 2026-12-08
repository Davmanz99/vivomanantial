import '../../domain/entities/chapter_mark.dart';
import '../../domain/repositories/reading_progress_repository.dart';
import '../datasources/read_chapters_local_data_source.dart';
import '../datasources/reading_progress_remote_data_source.dart';

class ReadingProgressRepositoryImpl implements ReadingProgressRepository {
  ReadingProgressRepositoryImpl(this._local, [this._remote]);

  final ReadChaptersLocalDataSource _local;

  /// Absent in a build without a backend.
  final ReadingProgressRemoteDataSource? _remote;

  @override
  Map<String, ChapterMark> load() => _local.readAll();

  @override
  Future<void> save(Map<String, ChapterMark> marks) => _local.writeAll(marks);

  @override
  bool get canSync => _remote != null;

  @override
  Future<List<ChapterMark>> fetchRemote(String userId) async =>
      await _remote?.fetchAll(userId) ?? const [];

  @override
  Future<void> pushRemote(String userId, Iterable<ChapterMark> marks) async {
    if (marks.isEmpty) return;
    await _remote?.upsert(userId, marks);
  }
}
