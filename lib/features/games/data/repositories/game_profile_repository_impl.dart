import '../../domain/entities/game_profile.dart';
import '../../domain/repositories/game_profile_repository.dart';
import '../datasources/game_profile_local_data_source.dart';

class GameProfileRepositoryImpl implements GameProfileRepository {
  GameProfileRepositoryImpl(this._dataSource);

  final GameProfileLocalDataSource _dataSource;

  @override
  GameProfile load() => _dataSource.read();

  @override
  Future<void> save(GameProfile profile) => _dataSource.write(profile);
}
