import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Stands in when this build has no backend: nobody is ever signed in, and
/// the account section stays out of sight. Also what every test gets unless
/// it supplies its own.
class UnavailableAuthRepository implements AuthRepository {
  const UnavailableAuthRepository();

  @override
  bool get isAvailable => false;

  @override
  AppUser? get currentUser => null;

  @override
  Stream<AppUser?> authStateChanges() => const Stream.empty();

  static const _failure = AuthFailure('Esta versión de la app no tiene cuentas.');

  @override
  Future<void> signInWithGoogle() => Future.error(_failure);

  @override
  Future<void> sendMagicLink(String email) => Future.error(_failure);

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() => Future.error(_failure);
}
