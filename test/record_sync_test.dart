import 'package:flutter_test/flutter_test.dart';
import 'package:vivo_manantial/features/games/domain/entities/game_profile.dart';
import 'package:vivo_manantial/features/quizzes/presentation/quiz_links.dart';
import 'package:vivo_manantial/features/service/presentation/providers/shared_service_providers.dart';
import 'package:vivo_manantial/features/sync/domain/sync_record.dart';

void main() {
  final t1 = DateTime.utc(2026, 12, 1);
  final t2 = DateTime.utc(2026, 12, 2);
  final t3 = DateTime.utc(2026, 12, 3);

  group('reconcileRecords', () {
    test('sube lo que solo está en el teléfono', () {
      final result = reconcileRecords(
        local: {
          'a': LocalRecord(const {'text': 'hola'}, t1)
        },
        ledger: const {},
        remote: const [],
      );
      expect(result.live, {
        'a': {'text': 'hola'}
      });
      expect(result.toPush.single.key, 'a');
      expect(result.toPush.single.updatedAt, t1);
      expect(result.localChanged, isFalse);
    });

    test('baja lo que solo está en la cuenta', () {
      final result = reconcileRecords(
        local: const {},
        ledger: const {},
        remote: [
          SyncRecord(key: 'b', data: const {'text': 'nube'}, updatedAt: t1)
        ],
      );
      expect(result.live, {
        'b': {'text': 'nube'}
      });
      expect(result.toPush, isEmpty);
      expect(result.localChanged, isTrue);
    });

    test('gana el cambio más reciente', () {
      final result = reconcileRecords(
        local: {
          'a': LocalRecord(const {'text': 'viejo'}, t1)
        },
        ledger: {'a': LedgerEntry(updatedAt: t1)},
        remote: [
          SyncRecord(key: 'a', data: const {'text': 'nuevo'}, updatedAt: t2)
        ],
      );
      expect(result.live['a'], {'text': 'nuevo'});
      expect(result.toPush, isEmpty);

      final mine = reconcileRecords(
        local: {
          'a': LocalRecord(const {'text': 'mío'}, t1)
        },
        ledger: {'a': LedgerEntry(updatedAt: t3)},
        remote: [
          SyncRecord(key: 'a', data: const {'text': 'nube'}, updatedAt: t2)
        ],
      );
      expect(mine.live['a'], {'text': 'mío'});
      expect(mine.toPush.single.data, {'text': 'mío'});
    });

    test('un borrado en otro teléfono borra aquí, y no vuelve a subirse', () {
      final result = reconcileRecords(
        local: {
          'a': LocalRecord(const {'text': 'x'}, t1)
        },
        ledger: {'a': LedgerEntry(updatedAt: t1)},
        remote: [SyncRecord(key: 'a', data: null, updatedAt: t2)],
      );
      expect(result.live, isEmpty);
      expect(result.localChanged, isTrue);
      expect(result.toPush, isEmpty);
      expect(result.ledger['a']!.deleted, isTrue);
    });

    test('un borrado aquí se manda a la cuenta', () {
      final result = reconcileRecords(
        local: const {},
        ledger: {'a': LedgerEntry(updatedAt: t3, deleted: true)},
        remote: [
          SyncRecord(key: 'a', data: const {'text': 'x'}, updatedAt: t2)
        ],
      );
      expect(result.live, isEmpty);
      expect(result.toPush.single.isDeleted, isTrue);
      expect(result.localChanged, isFalse);
    });

    test('volver a guardar algo borrado lo recupera', () {
      final result = reconcileRecords(
        local: {
          'a': LocalRecord(const {'text': 'otra vez'}, t1)
        },
        ledger: {'a': LedgerEntry(updatedAt: t3)},
        remote: [SyncRecord(key: 'a', data: null, updatedAt: t2)],
      );
      expect(result.live['a'], {'text': 'otra vez'});
      expect(result.toPush.single.isDeleted, isFalse);
    });

    test('el orden de las claves del JSON no cuenta como cambio', () {
      final result = reconcileRecords(
        local: {
          'a': LocalRecord(const {'x': 1, 'y': 2}, t1)
        },
        ledger: {'a': LedgerEntry(updatedAt: t1)},
        remote: [
          SyncRecord(key: 'a', data: const {'y': 2, 'x': 1}, updatedAt: t1)
        ],
      );
      expect(result.localChanged, isFalse);
      expect(result.toPush, isEmpty);
    });

    test('con merge, combina en vez de elegir uno', () {
      final result = reconcileRecords(
        local: {
          'p': LocalRecord(const {'n': 5}, t1)
        },
        ledger: const {},
        remote: [
          SyncRecord(key: 'p', data: const {'n': 3}, updatedAt: t2)
        ],
        merge: (a, b) => {'n': (a['n'] as int) + (b['n'] as int)},
        now: t3,
      );
      expect(result.live['p'], {'n': 8});
      expect(result.toPush.single.updatedAt, t3);
    });
  });

  test('el perfil de juegos combinado nunca pierde lo ganado', () {
    const phone = GameProfile(
      xp: 900,
      dayStreak: 4,
      lastPlayedDay: '2026-12-10',
      statsByMode: {'trivia': GameStats(bestScore: 80, gamesPlayed: 10)},
    );
    const tablet = GameProfile(
      xp: 400,
      dayStreak: 2,
      lastPlayedDay: '2026-12-11',
      statsByMode: {
        'trivia': GameStats(bestScore: 95, gamesPlayed: 3),
        'rosco': GameStats(bestScore: 20, gamesPlayed: 1),
      },
    );

    final merged = phone.mergedWith(tablet);
    expect(merged.xp, 900);
    expect(merged.lastPlayedDay, '2026-12-11');
    expect(merged.dayStreak, 2);
    expect(merged.statsByMode['trivia']!.bestScore, 95);
    expect(merged.statsByMode['trivia']!.gamesPlayed, 10);
    expect(merged.statsByMode['rosco']!.gamesPlayed, 1);
  });

  test('el enlace de un culto compartido abre su pantalla en la app', () {
    expect(quizRouteFromLink(Uri.parse(sharedServiceUrl('ABCD2345'))), '/compartido/ABCD2345');
  });
}
