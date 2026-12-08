import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../data/repositories/supabase_auth_repository.dart';
import '../../data/repositories/unavailable_auth_repository.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Whether Supabase finished initialising in `main`. Overridden there with
/// the real answer; false everywhere else, tests included, so nothing ever
/// reaches for a client that was never set up.
final supabaseReadyProvider = Provider<bool>((ref) => false);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (!ref.watch(supabaseReadyProvider)) return const UnavailableAuthRepository();
  return SupabaseAuthRepository(Supabase.instance.client.auth);
});

final authUserProvider = NotifierProvider<AuthUserController, AppUser?>(AuthUserController.new);

/// Who is signed in, or null.
///
/// Synchronous on purpose: the session is restored from the device before
/// the first frame, so a screen can tell straight away whether to offer
/// "Entrar" or show the account — no spinner for something already known.
class AuthUserController extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.authStateChanges().listen((user) => state = user);
    ref.onDispose(subscription.cancel);
    return repository.currentUser;
  }
}
