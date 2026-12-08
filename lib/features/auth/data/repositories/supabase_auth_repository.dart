import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  bool get isAvailable => true;

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() =>
      _auth.onAuthStateChange.map((state) => _toAppUser(state.session?.user));

  /// Where the browser sends the reader back once they are signed in.
  ///
  /// On the web that is the page they are already on — the app *is* the
  /// page, including its folder (GitHub Pages serves it under
  /// /vivomanantial/), minus the route after the #. Everywhere else it is the
  /// app's own link, which Android and Windows hand back to the running app.
  String get _redirectTo =>
      kIsWeb ? '${Uri.base.origin}${Uri.base.path}' : SupabaseConfig.authRedirectUri;

  @override
  Future<void> signInWithGoogle() async {
    try {
      final opened = await _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _redirectTo,
        // The system browser rather than an in-app web view: it is where the
        // reader is already signed in to Google, and Google refuses web views.
        authScreenLaunchMode:
            kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
      );
      if (!opened) {
        throw const AuthFailure('No se pudo abrir el navegador para entrar con Google.');
      }
    } on AuthException catch (error) {
      throw AuthFailure(_describe(error));
    }
  }

  @override
  Future<void> sendMagicLink(String email) async {
    try {
      await _auth.signInWithOtp(
        email: email.trim(),
        emailRedirectTo: _redirectTo,
      );
    } on AuthException catch (error) {
      throw AuthFailure(_describe(error));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on AuthException catch (error) {
      throw AuthFailure(_describe(error));
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _client.rpc<void>('delete_my_account');
    } on PostgrestException catch (error) {
      debugPrint('Error al eliminar la cuenta: ${error.code} ${error.message}');
      throw const AuthFailure(
        'No se pudo eliminar la cuenta. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
    // The account is gone, so the server has nothing left to sign out of:
    // only forget the session kept on this device.
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } on AuthException catch (error) {
      debugPrint('Cuenta eliminada; cierre de sesión local: ${error.message}');
    }
  }

  static AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    final metadata = user.userMetadata ?? const {};
    final name = metadata['full_name'] ?? metadata['name'];
    return AppUser(
      id: user.id,
      email: user.email,
      displayName: name is String ? name : null,
    );
  }

  /// Supabase's own messages are in English and written for developers.
  /// The few a reader can actually cause get a plain Spanish version.
  static String _describe(AuthException error) {
    final status = error.statusCode;
    if (status == '429' || error.code == 'over_email_send_rate_limit') {
      return 'Se enviaron demasiados correos seguidos. Espera unos minutos e inténtalo de nuevo.';
    }
    if (error.code == 'email_address_invalid' || error.code == 'validation_failed') {
      return 'Ese correo no parece válido. Revísalo e inténtalo de nuevo.';
    }
    debugPrint('Error de Supabase Auth: ${error.code} ${error.statusCode} ${error.message}');
    return 'No se pudo completar. Revisa tu conexión e inténtalo de nuevo.';
  }
}
