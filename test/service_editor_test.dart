import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/service/domain/entities/service_item.dart';
import 'package:vivo_manantial/features/service/presentation/pages/service_point_editor_page.dart';
import 'package:vivo_manantial/features/service/presentation/providers/service_order_providers.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

const _point = ServiceItem(
  kind: ServiceItemKind.moment,
  id: '1',
  title: 'Predicación',
);

Future<ProviderContainer> _pumpEditor(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);

  container.read(serviceOrderProvider.notifier).add(_point);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: ServicePointEditorPage(itemKey: _point.key),
      ),
    ),
  );

  return container;
}

void main() {
  testWidgets('the outline survives leaving the screen', (tester) async {
    final container = await _pumpEditor(tester);

    await tester.enterText(
      find.byType(TextField).last,
      '1. La gracia no se gana',
    );

    // Leaving the screen is what used to lose the edit: the save ran inside
    // `dispose`, where modifying a provider throws, so the one write meant to
    // catch everything typed in the last moments was the write that never
    // landed. Replacing the whole tree disposes the page the same way a back
    // gesture does.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: SizedBox())),
      ),
    );
    // The save is deferred to the frame after the teardown.
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(
      container.read(serviceItemsProvider).single.notes,
      '1. La gracia no se gana',
    );
  });

  testWidgets('a point emptied of its name keeps the one it had', (tester) async {
    final container = await _pumpEditor(tester);

    await tester.enterText(find.byType(TextField).first, '   ');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: SizedBox())),
      ),
    );
    await tester.pump();

    expect(container.read(serviceItemsProvider).single.title, 'Predicación');
  });

  testWidgets('leaving a point that was removed writes nothing back', (tester) async {
    final container = await _pumpEditor(tester);

    await tester.enterText(find.byType(TextField).last, 'texto perdido');
    container.read(serviceOrderProvider.notifier).remove(_point.key);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: SizedBox())),
      ),
    );
    await tester.pump();

    // The deferred save must not resurrect a point that was deleted while it
    // was open — the undo in the snackbar is the only way back.
    expect(container.read(serviceItemsProvider), isEmpty);
  });
}
