import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/auth/domain/entities/app_user.dart';
import 'package:vivo_manantial/features/auth/domain/repositories/auth_repository.dart';
import 'package:vivo_manantial/features/auth/presentation/providers/auth_providers.dart';
import 'package:vivo_manantial/features/bible/data/datasources/read_chapters_local_data_source.dart';
import 'package:vivo_manantial/features/bible/domain/entities/chapter_mark.dart';
import 'package:vivo_manantial/features/bible/domain/repositories/reading_progress_repository.dart';
import 'package:vivo_manantial/features/bible/presentation/providers/reading_progress_providers.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

/// The device side is real (shared preferences); the account side is a map
/// standing in for the `reading_progress` table.
class _FakeProgressRepository implements ReadingProgressRepository {
  _FakeProgressRepository(this._local);

  final ReadChaptersLocalDataSource _local;
  final remote = <String, ChapterMark>{};
  final pushes = <List<ChapterMark>>[];
  bool offline = false;

  @override
  Map<String, ChapterMark> load() => _local.readAll();

  @override
  Future<void> save(Map<String, ChapterMark> marks) => _local.writeAll(marks);

  @override
  bool get canSync => true;

  @override
  Future<List<ChapterMark>> fetchRemote(String userId) async {
    if (offline) throw Exception('sin conexión');
    return remote.values.toList();
  }

  @override
  Future<void> pushRemote(String userId, Iterable<ChapterMark> marks) async {
    if (offline) throw Exception('sin conexión');
    final list = marks.toList();
    if (list.isEmpty) return;
    pushes.add(list);
    for (final mark in list) {
      remote[mark.key] = mark;
    }
  }
}

class _FakeAuth implements AuthRepository {
  _FakeAuth([this._user]);

  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? _user;

  void signIn(AppUser user) {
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
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> sendMagicLink(String email) async {}
  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }

  @override
  Future<void> deleteAccount() => signOut();
}

const _ana = AppUser(id: 'ana', email: 'ana@example.com');

ChapterMark _mark(String book, int chapter, bool read, DateTime at) =>
    ChapterMark(book: book, chapter: chapter, read: read, updatedAt: at);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late _FakeProgressRepository progress;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    progress = _FakeProgressRepository(ReadChaptersLocalDataSource(prefs));
  });

  ProviderContainer makeContainer(_FakeAuth auth) {
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(auth),
      readingProgressRepositoryProvider.overrideWithValue(progress),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  group('mergeChapterMarks', () {
    final early = DateTime.utc(2026, 1, 1);
    final late = DateTime.utc(2026, 6, 1);

    test('the most recent change wins, wherever it was made', () {
      final merged = mergeChapterMarks(
        {'Juan|1': _mark('Juan', 1, true, early), 'Juan|2': _mark('Juan', 2, true, late)},
        [_mark('Juan', 1, false, late), _mark('Juan', 2, false, early)],
      );

      expect(merged['Juan|1']!.read, isFalse);
      expect(merged['Juan|2']!.read, isTrue);
    });

    test('chapters only one side has are kept', () {
      final merged = mergeChapterMarks(
        {'Juan|1': _mark('Juan', 1, true, early)},
        [_mark('Rut', 1, true, early)],
      );

      expect(merged.keys, containsAll(['Juan|1', 'Rut|1']));
    });

    test('on a tie the device keeps its own mark', () {
      final merged = mergeChapterMarks(
        {'Juan|1': _mark('Juan', 1, true, early)},
        [_mark('Juan', 1, false, early)],
      );

      expect(merged['Juan|1']!.read, isTrue);
    });
  });

  test('progress from before accounts is carried over as read', () async {
    SharedPreferences.setMockInitialValues({
      'bible_read_chapters': ['Juan|3', 'Primera de Juan|1', 'roto'],
    });
    final legacyPrefs = await SharedPreferences.getInstance();

    final marks = ReadChaptersLocalDataSource(legacyPrefs).readAll();

    expect(marks.keys, unorderedEquals(['Juan|3', 'Primera de Juan|1']));
    expect(marks.values.every((mark) => mark.read), isTrue);
    expect(marks['Juan|3']!.updatedAt, legacyMarkTime);
    // Written in the new shape, so the next launch reads it directly.
    expect(ReadChaptersLocalDataSource(legacyPrefs).readAll().keys, hasLength(2));
  });

  test('signing in brings the device and the account in line', () async {
    final day1 = DateTime.utc(2026, 3, 1);
    final day2 = DateTime.utc(2026, 3, 2);
    // On this device: Juan 1 read (day 1), Rut 1 read (day 2).
    await progress.save({
      'Juan|1': _mark('Juan', 1, true, day1),
      'Rut|1': _mark('Rut', 1, true, day2),
    });
    // In the account, from another phone: Juan 1 cleared later (day 2),
    // Mateo 5 read.
    progress.remote['Juan|1'] = _mark('Juan', 1, false, day2);
    progress.remote['Mateo|5'] = _mark('Mateo', 5, true, day1);

    final auth = _FakeAuth();
    final container = makeContainer(auth);
    expect(container.read(readChaptersProvider), {'Juan|1', 'Rut|1'});

    auth.signIn(_ana);
    await _settle();
    await _settle();

    expect(container.read(readChaptersProvider), {'Rut|1', 'Mateo|5'});
    // Only what the account was missing went up.
    expect(progress.pushes.single.map((mark) => mark.key), ['Rut|1']);
    // And the device keeps the merged result for next time.
    expect(progress.load()['Juan|1']!.read, isFalse);
  });

  test('a signed-in reader sends each change as it happens', () async {
    final container = makeContainer(_FakeAuth(_ana));
    await _settle();
    final controller = container.read(readChaptersProvider.notifier);

    controller.toggle('Salmos', 23);
    await _settle();
    expect(progress.remote['Salmos|23']!.read, isTrue);

    controller.toggle('Salmos', 23);
    await _settle();
    // Kept as "not read" rather than deleted, so other devices learn of it.
    expect(progress.remote['Salmos|23']!.read, isFalse);
  });

  test('offline, marking still works and catches up on the next sync', () async {
    progress.offline = true;
    final container = makeContainer(_FakeAuth(_ana));
    await _settle();

    container.read(readChaptersProvider.notifier).toggle('Hechos', 2);
    await _settle();
    expect(container.read(readChaptersProvider), {'Hechos|2'});
    expect(progress.remote, isEmpty);

    // Next launch, back online.
    progress.offline = false;
    final next = makeContainer(_FakeAuth(_ana));
    next.read(readChaptersProvider);
    await _settle();
    await _settle();

    expect(progress.remote['Hechos|2']!.read, isTrue);
  });

  test('without an account nothing is sent anywhere', () async {
    final container = makeContainer(_FakeAuth());
    container.read(readChaptersProvider.notifier).toggle('Juan', 1);
    await _settle();

    expect(progress.pushes, isEmpty);
    expect(container.read(readChaptersProvider), {'Juan|1'});
  });
}
