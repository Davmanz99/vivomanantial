import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/hymnal/presentation/providers/hymn_providers.dart';
import 'package:vivo_manantial/features/quizzes/presentation/quiz_links.dart';
import 'package:vivo_manantial/features/service/domain/entities/service_item.dart';
import 'package:vivo_manantial/features/service/domain/entities/service_order.dart';
import 'package:vivo_manantial/features/service/domain/service_link_codec.dart';
import 'package:vivo_manantial/features/service/presentation/pages/received_service_page.dart';
import 'package:vivo_manantial/features/service/presentation/pages/service_order_page.dart';
import 'package:vivo_manantial/features/service/presentation/providers/received_service_providers.dart';
import 'package:vivo_manantial/features/service/presentation/providers/service_order_providers.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

ServiceOrder _order(List<ServiceItem> items) =>
    ServiceOrder(id: 'original', name: 'Culto de Año Nuevo', savedAt: DateTime(2026), items: items);

const _sermon = ServiceItem(
  kind: ServiceItemKind.moment,
  id: '7',
  title: 'Predicación',
  notes: 'La gracia 🙏\nEfesios 2:8',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la copia llega entera, con la letra y los versículos', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    ]);
    addTearDown(container.dispose);
    final hymn = (await container.read(hymnListProvider.future)).first;

    final url = serviceCopyUrl(_order([
      ServiceItem(
        kind: ServiceItemKind.hymn,
        id: '${hymn.number}',
        title: hymn.title,
        route: '/hymnal/${hymn.number}',
        slides: [for (final stanza in hymn.verses) ServiceBlock(text: stanza)],
      ),
      const ServiceItem(
        kind: ServiceItemKind.verse,
        id: 'Juan|3|16',
        title: 'Juan 3:16',
        route: '/bible/Juan?chapter=3&verse=16',
      ),
      _sermon,
    ]));
    expect(url.length, lessThan(1000), reason: 'el enlace debe caber cómodo en un mensaje');

    // The whole way through the link the app receives.
    final route = quizRouteFromLink(Uri.parse(url))!;
    final received =
        (await container.read(receivedServiceProvider(route.substring('/recibir/'.length)).future))!;

    expect(received.name, 'Culto de Año Nuevo');
    expect(received.id, isNot('original'));
    expect(received.items[0].slides.map((s) => s.text), hymn.verses);
    expect(received.items[0].route, '/hymnal/${hymn.number}');
    expect(received.items[1].slides.single.text, contains('amó Dios'));
    expect(received.items[2].notes, _sermon.notes);
    expect(received.items[2].noteCitations.single.label, 'Efesios 2:8');
  });

  test('un enlace cortado o ajeno no se abre, pero tampoco falla', () {
    final data = ServiceLinkCodec.encode(_order([_sermon]));
    expect(ServiceLinkCodec.decode(data), isNotNull);
    for (final bad in ['', '1z', 'hola', data.substring(0, data.length ~/ 2), '${data.substring(0, 20)}z', '2$data']) {
      expect(ServiceLinkCodec.decode(bad), isNull, reason: bad);
    }
  });

  test('un enlace no puede traer rutas ajenas ni puntos repetidos', () {
    const hymn = ServiceItem(
      kind: ServiceItemKind.hymn,
      id: '23',
      title: 'Himno',
      route: '/account',
    );
    final order = ServiceLinkCodec.decode(ServiceLinkCodec.encode(_order([hymn, hymn])))!;
    expect(order.items.single.route, isNull);
  });

  testWidgets('se copia el enlace desde el culto y se guarda al recibirlo', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    ]);
    addTearDown(container.dispose);
    container.read(serviceOrderProvider.notifier).add(
          const ServiceItem(kind: ServiceItemKind.moment, id: '1', title: 'Oración'),
        );

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });

    final router = GoRouter(initialLocation: ServiceOrderPage.route, routes: [
      GoRoute(path: ServiceOrderPage.route, builder: (_, __) => const ServiceOrderPage()),
      GoRoute(
        path: '/recibir/:data',
        builder: (_, state) => ReceivedServicePage(data: state.pathParameters['data']!),
      ),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));

    // The other way out of the sheet: it must open the team's one in turn.
    await tester.tap(find.byTooltip('Enviar a alguien'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir con el equipo'));
    await tester.pumpAndSettle();
    expect(find.text('Esta versión de la app no puede compartir cultos.'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Enviar a alguien'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copiar el enlace de la copia'));
    await tester.pumpAndSettle();

    router.push(quizRouteFromLink(Uri.parse(copied!))!);
    await tester.pumpAndSettle();
    expect(find.text('Oración'), findsOneWidget);
    expect(container.read(serviceOrderProvider).orders, hasLength(1));

    await tester.tap(find.text('Guardar en mis cultos'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceivedServicePage), findsNothing);
    expect(container.read(serviceOrderProvider).orders, hasLength(2));
    expect(container.read(serviceItemsProvider).single.title, 'Oración');
  });
}
