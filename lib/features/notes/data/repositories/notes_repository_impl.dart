import '../../domain/entities/note.dart';
import '../../domain/repositories/notes_repository.dart';
import '../datasources/notes_local_data_source.dart';

class NotesRepositoryImpl implements NotesRepository {
  NotesRepositoryImpl(this._dataSource);

  final NotesLocalDataSource _dataSource;

  @override
  List<Note> load() => _dataSource.readAll();

  @override
  Future<void> save(List<Note> notes) => _dataSource.writeAll(notes);
}
