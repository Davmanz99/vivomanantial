import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/auth/domain/entities/app_user.dart';
import 'package:vivo_manantial/features/auth/presentation/providers/auth_providers.dart';
import 'package:vivo_manantial/features/bible/domain/entities/bible_verse.dart';
import 'package:vivo_manantial/features/bible/presentation/providers/bible_providers.dart';
import 'package:vivo_manantial/features/bible/presentation/widgets/verse_actions_sheet.dart';
import 'package:vivo_manantial/features/notes/domain/note_link_codec.dart';
import 'package:vivo_manantial/features/notes/domain/verse_note.dart';
import 'package:vivo_manantial/features/notes/presentation/pages/received_notes_page.dart';
import 'package:vivo_manantial/features/notes/presentation/pages/verse_notes_page.dart';
import 'package:vivo_manantial/features/notes/presentation/providers/notes_providers.dart';
import 'package:vivo_manantial/features/notes/presentation/providers/verse_notes_providers.dart';
import 'package:vivo_manantial/features/notes/presentation/widgets/verse_note_editor.dart';
import 'package:vivo_manantial/features/quizzes/presentation/quiz_links.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/features/sync/account_signal.dart';
import 'package:vivo_manantial/features/sync/data/user_records_remote_data_source.dart';
import 'package:vivo_manantial/features/sync/domain/sync_record.dart';
import 'package:vivo_manantial/features/sync/record_sync.dart';

const _john = (book: 'Juan', chapter: 3, verse: 16);
const _genesis = (book: 'Génesis', chapter: 1, verse: 1);
const _verse = BibleVerse(book: 'Juan', chapter: 3, number: 16, text: 'Porque de tal manera…');

/// The account, as both devices see it.
class _Account implements UserRecordsRemoteDataSource {
  final devices = <ProviderContainer>[];

  /// What the live channel does: every other open device hears of a change.
  void announce(String kind, ProviderContainer from) {
    for (final device in devices) {
      if (device != from) device.read(remoteChangeProvider(kind).notifier).state++;
    }
  }

  final records = <String, SyncRecord>{};

  @override
  Future<List<SyncRecord>> fetchAll(String userId, String kind) async =>
      [for (final e in records.entries) if (e.key.startsWith('$userId/$kind/')) e.value];

  @override
  Future<void> upsert(String userId, String kind, Iterable<SyncRecord> changed) async {
    for (final record in changed) {
      records['$userId/$kind/${record.key}'] = record;
    }
  }
}

class _SignedIn extends AuthUserController {
  @override
  AppUser? build() => const AppUser(id: 'david');
}

Future<SharedPreferences> _freshPrefs() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

/// A device with its own storage, signed in to [account].
Future<ProviderContainer> _device(_Account account) async {
  SharedPreferences.resetStatic();
  final prefs = await _freshPrefs();
  late final ProviderContainer container;
  container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    authUserProvider.overrideWith(_SignedIn.new),
    recordSyncProvider.overrideWith(
      (ref, kind) => RecordSync(
        prefs: prefs,
        kind: kind,
        remote: account,
        announce: (kind) => account.announce(kind, container),
      ),
    ),
  ]);
  addTearDown(container.dispose);
  account.devices.add(container);
  container.listen(notesProvider, (_, __) {});
  await pumpEventQueue();
  return container;
}

Future<ProviderContainer> _pump(WidgetTester tester, {String? open}) async {
  final prefs = await _freshPrefs();
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    bibleBookProvider.overrideWith((ref, book) async => [_verse]),
  ]);
  addTearDown(container.dispose);
  final router = GoRouter(routes: [
    GoRoute(
      path: '/',
      builder: (context, _) => Scaffold(
        body: TextButton(
          onPressed: () => VerseActionsSheet.show(context, verse: _verse, onListen: () {}),
          child: const Text('abrir'),
        ),
      ),
    ),
    GoRoute(path: VerseNotesPage.route, builder: (_, __) => const VerseNotesPage()),
    GoRoute(
      path: '/nota/:data',
      builder: (_, state) => ReceivedNotesPage(data: state.pathParameters['data']!),
    ),
  ]);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(routerConfig: router),
  ));
  if (open != null) router.push(open);
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('el enlace', () {
    test('lleva las notas y las devuelve en el orden de la Biblia', () {
      final url = notesCopyUrl(const [
        VerseNote(_john, 'El amor de Dios — ¡para todos!\nSegunda línea'),
        VerseNote(_genesis, 'En el principio'),
      ])!;
      final route = quizRouteFromLink(Uri.parse(url))!;
      final notes = NoteLinkCodec.decode(route.substring('/nota/'.length))!;
      expect(notes.map((n) => n.label), ['Génesis 1:1', 'Juan 3:16']);
      expect(notes.last.text, 'El amor de Dios — ¡para todos!\nSegunda línea');
    });

    test('dañado, cortado o con versículos imposibles no se lee', () {
      final data = NoteLinkCodec.encode(const [VerseNote(_john, 'hola')])!;
      expect(NoteLinkCodec.decode(data.substring(0, data.length - 4)), isNull);
      expect(NoteLinkCodec.decode('1abcz'), isNull);
      expect(NoteLinkCodec.decode(''), isNull);
      final impossible = NoteLinkCodec.encode(const [
        VerseNote((book: 'Juan', chapter: 99, verse: 1), 'x'),
        VerseNote((book: 'Nada', chapter: 1, verse: 1), 'x'),
      ])!;
      expect(NoteLinkCodec.decode(impossible), isNull);
    });
  });

  test('recibir una nota no borra la propia, ni se repite', () {
    expect(mergeNoteText(null, 'b'), 'b');
    expect(mergeNoteText('a', 'b'), 'a\n\nb');
    expect(mergeNoteText('a\n\nb', 'b'), 'a\n\nb');
  });

  test('con la misma cuenta, las notas van del celular a la compu y vuelven', () async {
    final account = _Account();
    final phone = await _device(account);
    final key = verseNoteKey(_john);

    phone.read(notesProvider.notifier).write(key, 'Escrita en el celular');
    await pumpEventQueue();

    final computer = await _device(account);
    expect(computer.read(verseNotesProvider).single.text, 'Escrita en el celular');

    // And back, with the app still open: nobody reopens it or asks.
    computer.read(notesProvider.notifier)
      ..write(key, 'Corregida en la compu')
      ..write(verseNoteKey(_genesis), 'Otra');
    await pumpEventQueue();
    expect(
      phone.read(verseNotesProvider).map((n) => '${n.label}: ${n.text}'),
      ['Génesis 1:1: Otra', 'Juan 3:16: Corregida en la compu'],
    );

    phone.read(notesProvider.notifier).remove(key);
    await pumpEventQueue();
    expect(computer.read(verseNotesProvider).single.label, 'Génesis 1:1');
  });

  testWidgets('se escribe desde el versículo y se guarda sola', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escribir una nota'));
    await tester.pumpAndSettle();
    expect(find.byType(VerseNoteEditor), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Dios amó primero');
    await tester.pump(const Duration(seconds: 4));
    expect(container.read(verseNotesProvider).single.text, 'Dios amó primero');
  });

  testWidgets('lo que llega de la cuenta no lo pisa el editor abierto', (tester) async {
    final container = await _pump(tester);
    final notes = container.read(notesProvider.notifier)..write(verseNoteKey(_john), 'vieja');
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver mi nota'));
    await tester.pumpAndSettle();
    notes.write(verseNoteKey(_john), 'nueva');
    await tester.pumpAndSettle();
    expect(find.text('nueva'), findsOneWidget);

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(container.read(verseNotesProvider).single.text, 'nueva');
  });

  testWidgets('la lista comparte por enlace y lo recibido se guarda al pedirlo', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    final sender = await _pump(tester, open: VerseNotesPage.route);
    sender.read(notesProvider.notifier).write(verseNoteKey(_john), 'Para compartir');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Compartir la nota de Juan 3:16'));
    await tester.pumpAndSettle();
    expect(find.text('Mostrar código QR'), findsOneWidget);
    await tester.tap(find.text('Copiar el enlace'));
    await tester.pumpAndSettle();
    expect(copied, isNotNull);

    await tester.pumpWidget(const SizedBox());
    SharedPreferences.resetStatic();
    final receiver = await _pump(tester, open: quizRouteFromLink(Uri.parse(copied!)));
    expect(find.text('Para compartir'), findsOneWidget);
    expect(find.text(_verse.text), findsOneWidget);
    expect(receiver.read(verseNotesProvider), isEmpty);

    await tester.tap(find.text('Guardar en mis notas'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceivedNotesPage), findsNothing);
    expect(receiver.read(verseNotesProvider).single.text, 'Para compartir');
  });
}
