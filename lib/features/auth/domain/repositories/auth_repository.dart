import '../entities/app_user.dart';

/// Signing in and out. Optional throughout: the app works fully without an
/// account, and an account only adds keeping progress across devices.
abstract class AuthRepository {
  /// Whether this build can sign in at all. False when it was compiled
  /// without a backend, or the backend could not be reached at startup —
  /// the account section is then hidden rather than shown broken.
  bool get isAvailable;

  /// Who is signed in right now, restored from the device on launch.
  AppUser? get currentUser;

  /// Every change of who is signed in, including one that finishes in the
  /// browser and comes back to the app through a link.
  Stream<AppUser?> authStateChanges();

  /// Opens Google's sign-in in the browser. Returns once the browser is
  /// open; the result arrives later through [authStateChanges].
  Future<void> signInWithGoogle();

  /// E-mails [email] a link that signs in whoever opens it, creating the
  /// account the first time.
  Future<void> sendMagicLink(String email);

  Future<void> signOut();

  /// Deletes the signed-in account and everything stored with it — progress,
  /// church, quizzes and games — then signs out. Cannot be undone. What was
  /// only ever kept on this device stays.
  Future<void> deleteAccount();
}

/// A sign-in step that failed, worded for the reader.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
