import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/games/presentation/providers/rosco_controller.dart';
import 'package:vivo_manantial/features/games/presentation/providers/trivia_controller.dart';
import 'package:vivo_manantial/features/games/presentation/providers/true_false_controller.dart';
import 'package:vivo_manantial/features/games/presentation/providers/verse_gap_controller.dart';
import 'package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart';

Future<ProviderContainer> makeContainer() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // "Jugar otra vez" rebuilds the round through `invalidateSelf`. Riverpod
  // reuses the same notifier instance for that rebuild, so anything the
  // controller latched during the previous life has to be released — or the
  // new round comes up dead: clock frozen at full, taps ignored.
  test('Duelo Bíblico sigue respondiendo después de "Jugar otra vez"', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);

    const config = TriviaConfig();
    final subscription = container.listen(triviaControllerProvider(config), (_, __) {});
    addTearDown(subscription.close);

    await container.read(triviaControllerProvider(config).future);
    container.read(triviaControllerProvider(config).notifier).restart();
    await container.read(triviaControllerProvider(config).future);

    final restarted = container.read(triviaControllerProvider(config)).requireValue;
    expect(restarted.revealed, isFalse, reason: 'la ronda nueva empieza sin respuesta');

    container
        .read(triviaControllerProvider(config).notifier)
        .answer(restarted.currentOptions.first);

    final answered = container.read(triviaControllerProvider(config)).requireValue;
    expect(answered.revealed, isTrue, reason: 'la respuesta no llegó a la pantalla');
    expect(answered.reviews, hasLength(1));
  });

  test('Verdadero o Falso sigue respondiendo después de "Jugar otra vez"', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);

    final subscription = container.listen(trueFalseControllerProvider, (_, __) {});
    addTearDown(subscription.close);

    await container.read(trueFalseControllerProvider.future);
    container.read(trueFalseControllerProvider.notifier).restart();
    await container.read(trueFalseControllerProvider.future);

    container.read(trueFalseControllerProvider.notifier).answer(true);

    final answered = container.read(trueFalseControllerProvider).requireValue;
    expect(answered.revealed, isTrue, reason: 'la respuesta no llegó a la pantalla');
    expect(answered.reviews, hasLength(1));
  });

  test('Versículo Perdido sigue respondiendo después de "Jugar otra vez"', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);

    final subscription = container.listen(verseGapControllerProvider, (_, __) {});
    addTearDown(subscription.close);

    await container.read(verseGapControllerProvider.future);
    container.read(verseGapControllerProvider.notifier).restart();
    final restarted = await container.read(verseGapControllerProvider.future);

    container
        .read(verseGapControllerProvider.notifier)
        .answer(restarted.current.options.first);

    final answered = container.read(verseGapControllerProvider).requireValue;
    expect(answered.revealed, isTrue, reason: 'la respuesta no llegó a la pantalla');
    expect(answered.reviews, hasLength(1));
  });

  test('Rosco sigue respondiendo después de "Jugar otra vez"', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);

    final subscription = container.listen(roscoControllerProvider, (_, __) {});
    addTearDown(subscription.close);

    await container.read(roscoControllerProvider.future);
    container.read(roscoControllerProvider.notifier).restart();
    final restarted = await container.read(roscoControllerProvider.future);
    final letters = restarted.round.items.length;

    container.read(roscoControllerProvider.notifier).answer(restarted.current.answer);

    final answered = container.read(roscoControllerProvider).requireValue;
    expect(answered.correctCount, 1);
    expect(answered.remaining, letters - 1, reason: 'el rosco no avanzó de letra');
  });

  test('el reloj corre en la ronda reiniciada', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);

    final subscription = container.listen(trueFalseControllerProvider, (_, __) {});
    addTearDown(subscription.close);

    await container.read(trueFalseControllerProvider.future);
    container.read(trueFalseControllerProvider.notifier).restart();
    await container.read(trueFalseControllerProvider.future);

    final started = container.read(trueFalseControllerProvider).requireValue.secondsLeft;
    expect(started, trueFalseRoundSeconds);

    // Real time, because the countdown is a real `Timer.periodic`.
    await Future<void>.delayed(const Duration(milliseconds: 1300));

    final later = container.read(trueFalseControllerProvider).requireValue.secondsLeft;
    expect(later, lessThan(started), reason: 'el cronómetro quedó congelado');
  });
}
