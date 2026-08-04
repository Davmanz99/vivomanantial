import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_utils.dart';
import '../../data/datasources/daily_verse_local_data_source.dart';
import '../../data/repositories/daily_verse_repository_impl.dart';
import '../../domain/entities/daily_verse.dart';
import '../../domain/repositories/daily_verse_repository.dart';

final dailyVerseRepositoryProvider = Provider<DailyVerseRepository>((ref) {
  return DailyVerseRepositoryImpl(DailyVerseLocalDataSource());
});

final allDailyVersesProvider = FutureProvider<List<DailyVerse>>((ref) {
  return ref.watch(dailyVerseRepositoryProvider).getAll();
});

/// The verse to show today, derived from the day of the year so it rotates
/// automatically without any persisted state.
final todayVerseProvider = FutureProvider<DailyVerse>((ref) async {
  final verses = await ref.watch(allDailyVersesProvider.future);
  final index = dayOfYearIndex(DateTime.now(), verses.length);
  return verses[index];
});
