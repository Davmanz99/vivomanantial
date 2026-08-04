import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vivo_manantial/features/bible/domain/bible_books.dart';
import 'package:vivo_manantial/features/bible/presentation/providers/reading_progress_providers.dart';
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

  test('starts with the whole Bible remaining', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);

    final summary = container.read(readingSummaryProvider);
    expect(summary.read, 0);
    expect(summary.total, totalBibleChapters);
    expect(summary.remaining, totalBibleChapters);
    expect(summary.fraction, 0);
  });

  test('what is left drops as chapters are read', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(readChaptersProvider.notifier);

    controller.toggle('Juan', 1);
    controller.toggle('Juan', 2);

    final summary = container.read(readingSummaryProvider);
    expect(summary.read, 2);
    expect(summary.remaining, totalBibleChapters - 2);
    // read + remaining must always account for the whole Bible.
    expect(summary.read + summary.remaining, summary.total);
  });

  test('a book reports its own percentage, not the whole Bible', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(readChaptersProvider.notifier);

    // Six of Mateo's 28 chapters.
    for (var chapter = 1; chapter <= 6; chapter++) {
      controller.toggle('Mateo', chapter);
    }

    final summary = container.read(bookSummaryProvider('Mateo'));
    expect(summary.read, 6);
    expect(summary.total, 28);
    expect(formatPercent(summary.fraction), '21%');
    expect(summary.isComplete, isFalse);

    // The same six chapters measured against the whole Bible are a rounding
    // error — 0.5% against 21% — which is exactly why the plan counts per
    // book instead.
    final globalFraction = container.read(readingSummaryProvider).fraction;
    expect(globalFraction * 100, lessThan(1));
    expect(summary.fraction, greaterThan(globalFraction * 20));
  });

  test('finishing every chapter completes the book', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(readChaptersProvider.notifier);

    // Judas has a single chapter, so one mark finishes it.
    controller.toggle('Judas', 1);

    final summary = container.read(bookSummaryProvider('Judas'));
    expect(summary.isComplete, isTrue);
    expect(formatPercent(summary.fraction), '100%');
  });

  test('an untouched book reports zero without dividing by zero', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);

    final summary = container.read(bookSummaryProvider('Rut'));
    expect(summary.read, 0);
    expect(summary.total, 4);
    expect(summary.fraction, 0);
    expect(summary.isComplete, isFalse);
  });

  test('marking a chapter moves the progress', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(readChaptersProvider.notifier);

    expect(controller.toggle('Juan', 3), isTrue);

    expect(controller.isRead('Juan', 3), isTrue);
    expect(controller.isRead('Juan', 4), isFalse);
    expect(container.read(readingSummaryProvider).read, 1);
    expect(container.read(bookProgressProvider('Juan')), 1);
  });

  test('marking the same chapter again clears it', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(readChaptersProvider.notifier);

    controller.toggle('Juan', 3);
    expect(controller.toggle('Juan', 3), isFalse);

    expect(controller.isRead('Juan', 3), isFalse);
    expect(container.read(readingSummaryProvider).read, 0);
  });

  test('progress is counted per book', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(readChaptersProvider.notifier);

    controller.toggle('Juan', 1);
    controller.toggle('Juan', 2);
    controller.toggle('Hechos', 1);

    expect(container.read(bookProgressProvider('Juan')), 2);
    expect(container.read(bookProgressProvider('Hechos')), 1);
    expect(container.read(readingSummaryProvider).read, 3);
  });

  test('a book name that prefixes another does not bleed into its count', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(readChaptersProvider.notifier);

    // "Juan" is a prefix of "1 Juan" only in the other direction, but the
    // separator is what guarantees neither can absorb the other's chapters.
    controller.toggle('1 Juan', 1);

    expect(container.read(bookProgressProvider('Juan')), 0);
    expect(container.read(bookProgressProvider('1 Juan')), 1);
  });

  test('resetting a book leaves other books untouched', () async {
    final container = await makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(readChaptersProvider.notifier);

    controller.toggle('Juan', 1);
    controller.toggle('Juan', 2);
    controller.toggle('Hechos', 1);

    controller.clearBook('Juan');

    expect(container.read(bookProgressProvider('Juan')), 0);
    expect(container.read(bookProgressProvider('Hechos')), 1);
  });

  test('progress survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final first = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    first.read(readChaptersProvider.notifier).toggle('Salmos', 23);
    first.dispose();

    // A fresh container stands in for the next app launch, reading back the
    // same preferences.
    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(second.dispose);

    expect(second.read(readChaptersProvider.notifier).isRead('Salmos', 23), isTrue);
    expect(second.read(readingSummaryProvider).read, 1);
  });
}
