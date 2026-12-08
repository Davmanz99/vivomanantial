import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/features/auth/domain/entities/app_user.dart';
import 'package:vivo_manantial/features/home/presentation/widgets/home_greeting.dart';

void main() {
  group('firstName', () {
    test('el nombre de Google da el primer nombre', () {
      const user = AppUser(
        id: '1',
        email: 'davidmanzorvillagra99@gmail.com',
        displayName: 'David Manzor Villagra',
      );
      expect(user.firstName, 'David');
    });

    test('sin nombre, sale del principio del correo', () {
      expect(const AppUser(id: '1', email: 'ana.perez@gmail.com').firstName, 'Ana');
      expect(const AppUser(id: '1', email: 'JUAN_soto@gmail.com').firstName, 'Juan');
      expect(const AppUser(id: '1', email: 'maria92@gmail.com').firstName, 'Maria');
    });

    test('un correo con el nombre todo junto no se adivina', () {
      expect(const AppUser(id: '1', email: 'davidmanzorvillagra99@gmail.com').firstName, isNull);
      expect(const AppUser(id: '1', email: '1234@gmail.com').firstName, isNull);
      expect(const AppUser(id: '1').firstName, isNull);
    });

    test('respeta cómo escribe Google el nombre', () {
      expect(const AppUser(id: '1', displayName: 'mcKenzie Ross').firstName, 'McKenzie');
    });
  });

  test('el título saluda por nombre cuando lo hay', () {
    final morning = DateTime(2026, 12, 8, 9);
    expect(homeTitle(morning, firstName: 'David'), 'Bienvenido, David');
    expect(homeTitle(morning), 'Buenos días');
  });
}
