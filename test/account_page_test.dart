import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/auth/domain/entities/app_user.dart';
import 'package:vivo_manantial/features/auth/domain/repositories/auth_repository.dart';
import 'package:vivo_manantial/features/auth/presentation/providers/auth_providers.dart';
import 'package:vivo_manantial/features/auth/presentation/widgets/account_invite.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/main.dart';
import 'package:vivo_manantial/routes/app_router.dart';

/// Stands in for Supabase: records what was asked of it and lets the test
/// decide when someone "comes back from the browser" signed in.
class _FakeAuthRepository implements AuthRepository {
  final _changes = StreamController<AppUser?>.broadcast();
  final sentLinks = <String>[];
  int googleRequests = 0;
  int deletions = 0;
  AppUser? _user;

  void signInAs(AppUser user) {
    _user = user;
    _changes.add(user);
  }

  @override
  bool get isAvailable => true;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> authStateChanges() => _changes.stream;

  @override
  Future<void> signInWithGoogle() async => googleRequests++;

  @override
  Future<void> sendMagicLink(String email) async => sentLinks.add(email);

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    deletions++;
    await signOut();
  }
}

Future<void> _openSettings(WidgetTester tester, List<Override> overrides) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs), ...overrides],
      child: const VivoManantialApp(),
    ),
  );
  // Let the splash run out first, then go: the router is global, so another
  // test may have left it elsewhere.
  await tester.pump(const Duration(seconds: 3));
  appRouter.go('/settings');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin backend, Ajustes no ofrece cuenta', (tester) async {
    await _openSettings(tester, const []);

    expect(find.text('Ampliar toda la app'), findsOneWidget);
    expect(find.text('Cuenta'), findsNothing);
  });

  testWidgets('entrar con correo, con Google y cerrar sesión', (tester) async {
    final auth = _FakeAuthRepository();
    await _openSettings(tester, [authRepositoryProvider.overrideWithValue(auth)]);

    expect(find.text('Entra para guardar tu progreso en la nube.'), findsOneWidget);
    await tester.tap(find.text('Cuenta'));
    await tester.pumpAndSettle();

    // A malformed address is caught before anything is sent.
    await tester.enterText(find.byType(TextField), 'sin-arroba');
    await tester.tap(find.text('Enviarme un enlace para entrar'));
    await tester.pump();
    expect(auth.sentLinks, isEmpty);
    expect(find.textContaining('Escribe tu correo completo'), findsOneWidget);

    await tester.enterText(find.byType(TextField), ' lector@example.com ');
    await tester.tap(find.text('Enviarme un enlace para entrar'));
    await tester.pumpAndSettle();
    expect(auth.sentLinks, ['lector@example.com']);
    expect(find.textContaining('Te enviamos un enlace a lector@example.com'), findsOneWidget);

    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    expect(auth.googleRequests, 1);

    // Coming back from the browser signed in turns the page into the account.
    auth.signInAs(const AppUser(id: 'u1', email: 'lector@example.com', displayName: 'Ana Pérez'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('lector@example.com'), findsOneWidget);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Continuar con Google'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('eliminar la cuenta pide confirmación', (tester) async {
    final auth = _FakeAuthRepository()
      ..signInAs(const AppUser(id: 'u1', email: 'lector@example.com', displayName: 'Ana'));
    await _openSettings(tester, [authRepositoryProvider.overrideWithValue(auth)]);
    await tester.tap(find.text('Cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Política de privacidad'), findsOneWidget);

    // Backing out of the dialog deletes nothing.
    await tester.tap(find.text('Eliminar cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar tu cuenta?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(auth.deletions, 0);
    expect(find.text('Ana'), findsOneWidget);

    await tester.tap(find.text('Eliminar cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar cuenta'));
    await tester.pumpAndSettle();
    expect(auth.deletions, 1);
    expect(find.text('Tu cuenta fue eliminada.'), findsOneWidget);
    expect(find.text('Continuar con Google'), findsOneWidget);
  });

  group('primer inicio', () {
    Future<SharedPreferences> openHome(WidgetTester tester, List<Override> overrides) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      appRouter.go('/');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs), ...overrides],
          child: const VivoManantialApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      return prefs;
    }

    testWidgets('ofrece seguir como invitado, una sola vez', (tester) async {
      final auth = _FakeAuthRepository();
      final prefs = await openHome(tester, [authRepositoryProvider.overrideWithValue(auth)]);

      expect(find.text('¿Quieres guardar tu progreso?'), findsOneWidget);
      await tester.tap(find.text('Continuar como invitado'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('¿Quieres guardar tu progreso?'), findsNothing);
      expect(find.text('Vivo Manantial'), findsWidgets);
      expect(auth.googleRequests, 0);
      expect(prefs.getBool(accountInviteSeenKey), isTrue);
    });

    testWidgets('"Entrar o crear cuenta" lleva a Cuenta', (tester) async {
      await openHome(tester, [authRepositoryProvider.overrideWithValue(_FakeAuthRepository())]);

      await tester.tap(find.text('Entrar o crear cuenta'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Continuar con Google'), findsOneWidget);
    });

    testWidgets('con sesión, el inicio saluda por el primer nombre', (tester) async {
      final auth = _FakeAuthRepository()
        ..signInAs(const AppUser(id: 'u1', email: 'x@example.com', displayName: 'David Manzor'));
      await openHome(tester, [authRepositoryProvider.overrideWithValue(auth)]);

      expect(find.text('Bienvenido, David'), findsOneWidget);
      // Already signed in, so nobody is asked to make an account.
      expect(find.text('¿Quieres guardar tu progreso?'), findsNothing);
    });

    testWidgets('sin backend no pregunta nada', (tester) async {
      await openHome(tester, const []);

      expect(find.text('¿Quieres guardar tu progreso?'), findsNothing);
    });
  });
}
