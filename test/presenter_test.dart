import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' show Color;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vivo_manantial/features/bible/domain/entities/bible_verse.dart';
import 'package:vivo_manantial/features/hymnal/domain/entities/hymn.dart';
import 'package:vivo_manantial/features/presenter/data/cast_pages.dart';
import 'package:vivo_manantial/features/presenter/data/cast_server.dart';
import 'package:vivo_manantial/features/presenter/domain/deck_builders.dart';
import 'package:vivo_manantial/features/presenter/domain/presenter_models.dart';
import 'package:vivo_manantial/features/presenter/presentation/providers/presenter_controller.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';
import 'package:vivo_manantial/features/service/domain/entities/service_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  _proseWidthTest();

  group('studio mode', () {
    late ProviderContainer container;
    final hymn = hymnDeck(const Hymn(number: 1, title: 'A', verses: ['1.- uno', '2.- dos']));
    final other = hymnDeck(const Hymn(number: 2, title: 'B', verses: ['1.- tres']));

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    });

    tearDown(() => container.dispose());

    PresenterState read() => container.read(presenterProvider);
    PresenterController controller() => container.read(presenterProvider.notifier);

    test('opening cues the first slide, the transition airs it and cues the next', () {
      controller().open(hymn);
      expect(read().previewSlide?.heading, 'Himno 1');
      expect(read().liveSlide, isNull);

      controller().take();
      expect(read().liveSlide?.heading, 'Himno 1');
      expect(read().previewSlide?.label, 'Estrofa 1');

      // Past the end of the live hymn, the next one opened is what is cued.
      controller().next();
      controller().next();
      controller().open(other);
      expect(read().liveSlide?.label, 'Estrofa 2');
      expect(read().previewDeck?.id, other.id);
      controller().next();
      expect(read().liveDeck?.id, other.id);
    });

    test('the custom style is kept and survives a restart', () async {
      final mine = StageTheme.all.first.copyWith(top: const Color(0xFF14532D), serif: false);
      controller().saveCustomTheme(mine);
      expect(read().theme.isCustom, isTrue);
      expect(read().themes.last.top, const Color(0xFF14532D));
      expect(read().toOutputJson()['theme']['top'], '#14532d');

      final prefs = await SharedPreferences.getInstance();
      final again = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(again.dispose);
      final restored = again.read(presenterProvider);
      expect(restored.theme.isCustom, isTrue);
      expect(restored.theme.serif, isFalse);
    });

    test('the text size is clamped and the join QR goes out with the state', () {
      controller().setScale(9);
      expect(read().scale, PresenterController.maxScale);
      controller().setScale(0);
      expect(read().scale, PresenterController.minScale);

      expect(read().toOutputJson().containsKey('join'), isFalse);
      controller().setShowJoinQr(true);
      // No server in this test, so no address to encode yet.
      expect(read().toOutputJson().containsKey('join'), isFalse);
    });

    test('a point of the service goes straight on air, and a second click does not restart it', () {
      final hymn = hymnDeck(const Hymn(number: 7, title: 'Culto', verses: ['1.- Una', 'Coro:\nGloria', '2.- Dos']));
      controller().present(hymn);
      expect(read().liveDeck?.id, hymn.id);
      // The hymn's title first, while the room finds the page.
      expect(read().liveSlide?.text, isEmpty);
      expect(read().liveSlide?.heading, 'Himno 7');
      expect(read().previewSlide?.label, 'Estrofa 1');

      controller().next();
      controller().next();
      controller().present(hymn);
      expect(read().liveSlide?.label, 'Coro');
    });

    test('a click cues in studio mode and airs in direct mode', () {
      controller().select(hymn, 2);
      expect(read().liveSlide, isNull);
      expect(read().previewIndex, 2);

      controller().setStudioMode(false);
      controller().select(hymn, 2);
      expect(read().liveSlide?.label, 'Estrofa 2');
    });
  });

  group('deck builders', () {
    test('hymn stanzas lose their number and the chorus follows every stanza', () {
      final deck = hymnDeck(const Hymn(number: 5, title: 'Prueba', verses: [
        '1.- Primera línea\nSegunda',
        'CORO:\nGloria, gloria',
        '2.- Otra estrofa',
        '3.- La última',
      ]));
      // Its number comes first, large, for the room to find the page.
      expect((deck.slides.first.heading, deck.slides.first.label, deck.slides.first.text), ('Himno 5', 'Prueba', ''));
      final song = deck.slides.skip(1).toList();
      expect(song.map((slide) => slide.label), ['Estrofa 1', 'Coro', 'Estrofa 2', 'Coro', 'Estrofa 3', 'Coro']);
      expect(song[3].text, 'Gloria, gloria');
      expect(song.first.text, 'Primera línea\nSegunda');
      expect(song[1].text, 'Gloria, gloria');
      expect(deck.chorusIndex, 2);
      expect(song.first.heading, 'Himno 5 · Prueba');
    });

    test('a chorus typed at the foot of a stanza gets its own screen', () {
      // As hymn 198 is in the hymnal: first stanza unnumbered, chorus inside it.
      final deck = hymnDeck(const Hymn(number: 198, title: 'Lleno de angustia', verses: [
        'Lleno de angustia y temores,\nEn brava y obscura mar\nCORO:\nMira, alma turbada,\nTrae paz, dulce paz.',
        '2.- Contra las olas y el viento',
        '3.- Fuerte y solícito acude',
      ]));
      final song = deck.slides.skip(1).toList();
      expect(song.map((slide) => slide.label), ['Estrofa 1', 'Coro', 'Estrofa 2', 'Coro', 'Estrofa 3', 'Coro']);
      expect(song[0].text, 'Lleno de angustia y temores,\nEn brava y obscura mar');
      expect(song[1].text, 'Mira, alma turbada,\nTrae paz, dulce paz.');
    });

    test('every way the hymnal writes the chorus is recognised', () {
      for (final marker in ['CORO:\n', '**CORO:**\n', 'Coro\n', 'CORO;\n', 'CORO: ']) {
        final deck = hymnDeck(Hymn(number: 1, title: 't', verses: ['1.- Uno\n${marker}Gloria', '2.- Dos']));
        expect(deck.slides.skip(1).map((slide) => slide.text), ['Uno', 'Gloria', 'Dos', 'Gloria'], reason: marker);
      }
      // A lyric that only mentions a choir is left alone.
      final lyric = hymnDeck(const Hymn(number: 2, title: 't', verses: ['1.- Escuchad\nCon el coro de Belén']));
      expect(lyric.slides.last.text, 'Escuchad\nCon el coro de Belén');
      expect(lyric.slides, hasLength(2));
    });

    test('a hymn with no chorus keeps its stanzas as they are', () {
      final deck = hymnDeck(const Hymn(number: 6, title: 'Sin coro', verses: ['1.- Una', '2.- Dos']));
      expect(deck.slides.skip(1).map((slide) => slide.label), ['Estrofa 1', 'Estrofa 2']);
    });

    test('a typed-in point names the hymn or passage it stands for', () {
      ServiceItem moment(String title, [String? notes]) =>
          ServiceItem(kind: ServiceItemKind.moment, id: title, title: title, notes: notes);

      expect((serviceLookup(moment('Himno 102')) as HymnLookup).number, 102);
      expect((serviceLookup(moment('himno nº 5')) as HymnLookup).number, 5);
      final psalm = serviceLookup(moment('Salmos 62', 'SALMO 62')) as PassageLookup;
      expect(psalm.reference.label, 'Salmos 62');
      expect((serviceLookup(moment('Predicación', 'Tema: la fe\nHebreos 11:1-6')) as PassageLookup).reference.label,
          'Hebreos 11:1-6');
      expect(serviceLookup(moment('Bienvenida')), isNull);
      expect(serviceLookup(moment('Ofrenda', 'Hermano Juan')), isNull);
    });

    test('a reading opens with its title, then one verse per screen', () {
      final deck = passageDeck('Salmos 62', const [
        BibleVerse(book: 'Salmos', chapter: 62, number: 1, text: 'En Dios solamente'),
        BibleVerse(book: 'Salmos', chapter: 62, number: 2, text: 'Él solamente es mi roca'),
      ]);
      expect(deck.slides.first.text, isEmpty);
      expect(deck.slides.first.heading, 'Salmos 62');
      expect(deck.slides.first.label, 'Lectura bíblica');
      expect(deck.slides.skip(1).map((slide) => slide.text), ['En Dios solamente', 'Él solamente es mi roca']);
    });

    test('free text splits at blank lines', () {
      final deck = textDeck('Anuncios', 'Uno\n\n  \nDos\nsigue\n\nTres');
      expect(deck.slides.map((slide) => slide.text), ['Uno', 'Dos\nsigue', 'Tres']);
    });

    test('a written-out passage in the order becomes one slide per verse', () {
      const item = ServiceItem(
        kind: ServiceItemKind.moment,
        id: '1',
        title: 'Predicación',
        noteCitations: [ServiceBlock(label: 'Juan 3:16-17', text: '16. Porque de tal manera\n\n17. Porque no envió')],
      );
      final deck = serviceDeck(item);
      expect(deck.slides.map((slide) => slide.label), ['Juan 3:16', 'Juan 3:17']);
      expect(deck.slides.first.text, 'Porque de tal manera');
    });

    test('a moment with nothing to read is a title slide', () {
      const item = ServiceItem(kind: ServiceItemKind.moment, id: '2', title: 'Ofrenda');
      final deck = serviceDeck(item);
      expect(deck.slides, hasLength(1));
      expect(deck.slides.single.text, isEmpty);
      expect(deck.slides.single.heading, 'Ofrenda');
    });
  });

  group('cast server', () {
    late CastServer server;
    late HttpClient client;

    setUp(() async {
      // The test binding fakes every HttpClient with 400s; these talk to a
      // real server.
      HttpOverrides.global = null;
      server = CastServer();
      await server.start();
      client = HttpClient();
    });

    tearDown(() async {
      client.close(force: true);
      await server.dispose();
    });

    Uri url(String path) => Uri.parse('http://127.0.0.1:${server.port}$path');

    test('serves the pages', () async {
      for (final path in ['/', '/seguir', '/compartir']) {
        final response = await (await client.getUrl(url(path))).close();
        final body = await response.transform(utf8.decoder).join();
        expect(response.statusCode, 200, reason: path);
        expect(body, contains('<!DOCTYPE html>'));
      }
    });

    test('pushes the state to screens and takes comments', () async {
      final response = await (await client.getUrl(url('/eventos?rol=pantalla'))).close();
      final events = StreamController<String>();
      final lines = response.transform(utf8.decoder).listen(events.add);
      final received = StringBuffer();
      final gotState = Completer<void>();
      events.stream.listen((chunk) {
        received.write(chunk);
        if (received.toString().contains('Gloria') && !gotState.isCompleted) gotState.complete();
      });

      await Future<void>.delayed(const Duration(milliseconds: 100));
      server.publish({'mode': 'live', 'slide': const PresenterSlide(text: 'Gloria').toJson()});
      await gotState.future.timeout(const Duration(seconds: 3));
      expect(received.toString(), contains('event: estado'));

      final comment = server.comments.first;
      final post = await client.postUrl(url('/comentario'));
      post.headers.contentType = ContentType.json;
      post.write(jsonEncode({'nombre': 'Ana', 'texto': 'Oren por mi madre'}));
      expect((await post.close()).statusCode, HttpStatus.noContent);
      final got = await comment.timeout(const Duration(seconds: 3));
      expect(got.name, 'Ana');
      expect(got.text, 'Oren por mi madre');

      // A second one straight away is throttled.
      final again = await client.postUrl(url('/comentario'));
      again.write(jsonEncode({'texto': 'otra'}));
      expect((await again.close()).statusCode, HttpStatus.tooManyRequests);

      await lines.cancel();
    });
  });
}

/// On the old browser of a TV a verse came out as one thin line: the page has
/// to give running text a width of its own, and a narrower one beside the QR.
void _proseWidthTest() {
  test('a verse gets its own width on the TV page', () {
    expect(outputPageHtml, contains('.text.prose { width:84vw; max-width:84vw; flex:none; box-sizing:border-box; }'));
    expect(outputPageHtml, contains('body.join-on .text.prose { width:76vw; max-width:76vw; }'));
    expect(outputPageHtml, contains(r"slide.text.indexOf('\n') < 0 ? 'text prose' : 'text'"));
  });
}
