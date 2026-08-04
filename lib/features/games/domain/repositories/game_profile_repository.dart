import '../entities/game_profile.dart';

abstract class GameProfileRepository {
  GameProfile load();

  Future<void> save(GameProfile profile);
}
