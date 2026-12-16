import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/domain/bible_reference_parser.dart';
import '../../../bible/domain/entities/bible_verse.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../../sync/domain/sync_record.dart';
import '../../../sync/record_sync.dart';
import '../../data/datasources/game_content_local_data_source.dart';
import '../../data/datasources/game_profile_local_data_source.dart';
import '../../data/repositories/game_content_repository_impl.dart';
import '../../data/repositories/game_profile_repository_impl.dart';
import '../../domain/entities/answer_review.dart';
import '../../domain/entities/game_mode.dart';
import '../../domain/entities/game_profile.dart';
import '../../domain/entities/quiz_question.dart';
import '../../domain/entities/rosco_round.dart';
import '../../domain/entities/true_false_statement.dart';
import '../../domain/entities/verse_gap.dart';
import '../../domain/repositories/game_content_repository.dart';
import '../../domain/repositories/game_profile_repository.dart';

final gameContentRepositoryProvider = Provider<GameContentRepository>((ref) {
  return GameContentRepositoryImpl(GameContentLocalDataSource());
});

final gameProfileRepositoryProvider = Provider<GameProfileRepository>((ref) {
  return GameProfileRepositoryImpl(
    GameProfileLocalDataSource(ref.watch(sharedPreferencesProvider)),
  );
});

// The banks are deliberately not `autoDispose`: they are a few hundred small
// records read once, and keeping them warm means starting a second round
// doesn't flash a spinner.
final quizQuestionsProvider = FutureProvider<List<QuizQuestion>>((ref) {
  return ref.watch(gameContentRepositoryProvider).getQuizQuestions();
});

final trueFalseStatementsProvider = FutureProvider<List<TrueFalseStatement>>((ref) {
  return ref.watch(gameContentRepositoryProvider).getTrueFalseStatements();
});

final verseGapsProvider = FutureProvider<List<VerseGap>>((ref) {
  return ref.watch(gameContentRepositoryProvider).getVerseGaps();
});

final roscoRoundsProvider = FutureProvider<List<RoscoRound>>((ref) {
  return ref.watch(gameContentRepositoryProvider).getRoscoRounds();
});

/// Resolves a citation such as "Juan 3:16" to the verse as it reads in the
/// app's own Bible.
///
/// This is what makes the games teach rather than merely score: every
/// explanation can show the actual text, and every text can be opened in the
/// reader. Returns `null` for a citation that can't be resolved, so a content
/// slip degrades to "no verse shown" instead of an error screen.
final verseLookupProvider = FutureProvider.family<BibleVerse?, String>((ref, reference) async {
  final parsed = parseVerseCitation(reference);
  if (parsed == null) return null;

  final verses = await ref.watch(bibleRepositoryProvider).getVerses(
        parsed.book,
        chapter: parsed.chapter,
      );
  for (final verse in verses) {
    if (verse.number == parsed.verse) return verse;
  }
  return null;
});

final gameProfileProvider =
    NotifierProvider<GameProfileController, GameProfile>(GameProfileController.new);

/// Owns the player's XP, day streak and per-mode records.
///
/// Synchronous like the rest of the app's preference-backed state: the
/// profile is already in memory when the hub builds, so the summary screen
/// can show an updated best score in the same frame it appears.
///
/// With an account, the profile follows the player to every device as a
/// single record, combined rather than replaced (see [GameProfile.mergedWith]).
class GameProfileController extends Notifier<GameProfile> with SyncedRecords {
  static const _syncKey = 'profile';

  @override
  String get syncKind => 'game_profile';

  @override
  RecordMerge get syncMerge => (local, remote) =>
      GameProfile.fromJson(local).mergedWith(GameProfile.fromJson(remote)).toJson();

  @override
  GameProfile build() {
    watchAccount();
    return ref.watch(gameProfileRepositoryProvider).load();
  }

  @override
  Map<String, LocalRecord> syncSnapshot() {
    // A fresh install's empty profile is a placeholder, not progress.
    if (!recordSync.isTracked(_syncKey) && state.xp == 0 && state.statsByMode.isEmpty) {
      return const {};
    }
    return {_syncKey: LocalRecord(state.toJson(), legacyChoiceTime)};
  }

  @override
  void syncApply(Map<String, Map<String, dynamic>> live) {
    final json = live[_syncKey];
    if (json == null) return;
    state = GameProfile.fromJson(json);
    ref.read(gameProfileRepositoryProvider).save(state);
  }

  /// Folds a finished round into the profile. [daily] additionally marks
  /// today's challenge as done.
  void recordRound(GameMode mode, GameSummary summary, {bool daily = false}) {
    final now = DateTime.now();
    final today = dayKey(now);

    var next = state.afterRound(
      mode: mode,
      today: today,
      // Built by day arithmetic rather than by subtracting 24 hours, so the
      // streak survives daylight-saving changes.
      yesterday: dayKey(DateTime(now.year, now.month, now.day - 1)),
      score: summary.score,
      correct: summary.correct,
      answered: summary.answered,
      earnedXp: summary.xp,
    );

    if (daily && !state.hasPlayedDailyChallenge(today)) {
      next = next.withDailyChallenge(day: today, score: summary.score);
    }

    state = next;
    ref.read(gameProfileRepositoryProvider).save(next);
    syncChanged(upserts: {_syncKey: next.toJson()});
  }
}

/// Today's key, so the hub and the challenge agree on what "today" means.
final todayKeyProvider = Provider<String>((ref) => dayKey(DateTime.now()));

/// The seed the daily challenge draws its questions with. Derived from the
/// date itself (not from `hashCode`, which isn't stable across runs) so the
/// same day always yields the same ten questions, even after a restart.
final dailySeedProvider = Provider<int>((ref) {
  final now = DateTime.now();
  return now.year * 10000 + now.month * 100 + now.day;
});
