import 'game_mode.dart';

/// How much XP each level costs. Flat rather than escalating: the point of
/// the level is to show that playing regularly adds up, not to gate anything.
const _xpPerLevel = 500;

/// The player's record for a single game mode.
class GameStats {
  const GameStats({
    this.bestScore = 0,
    this.gamesPlayed = 0,
    this.correct = 0,
    this.answered = 0,
  });

  final int bestScore;
  final int gamesPlayed;
  final int correct;
  final int answered;

  double get accuracy => answered == 0 ? 0 : correct / answered;

  GameStats afterRound({required int score, required int correct, required int answered}) {
    return GameStats(
      bestScore: score > bestScore ? score : bestScore,
      gamesPlayed: gamesPlayed + 1,
      correct: this.correct + correct,
      answered: this.answered + answered,
    );
  }

  Map<String, dynamic> toJson() => {
        'bestScore': bestScore,
        'gamesPlayed': gamesPlayed,
        'correct': correct,
        'answered': answered,
      };

  /// The best of both records, field by field — see [GameProfile.mergedWith].
  GameStats mergedWith(GameStats other) => GameStats(
        bestScore: _max(bestScore, other.bestScore),
        gamesPlayed: _max(gamesPlayed, other.gamesPlayed),
        correct: _max(correct, other.correct),
        answered: _max(answered, other.answered),
      );

  static GameStats fromJson(Map<String, dynamic> json) {
    return GameStats(
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      gamesPlayed: (json['gamesPlayed'] as num?)?.toInt() ?? 0,
      correct: (json['correct'] as num?)?.toInt() ?? 0,
      answered: (json['answered'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Everything the games section remembers about the player: total XP, the
/// run of consecutive days played, the daily challenge's state and one
/// [GameStats] per mode.
///
/// Kept as a single immutable value written to preferences in one blob, so a
/// finished round can never leave half of the record updated.
class GameProfile {
  const GameProfile({
    this.xp = 0,
    this.dayStreak = 0,
    this.lastPlayedDay,
    this.dailyChallengeDay,
    this.dailyChallengeScore = 0,
    this.statsByMode = const {},
  });

  final int xp;

  /// Consecutive days with at least one finished round.
  final int dayStreak;

  /// `yyyy-MM-dd` of the last finished round, used to advance or reset
  /// [dayStreak].
  final String? lastPlayedDay;

  /// `yyyy-MM-dd` of the day the daily challenge was last completed.
  final String? dailyChallengeDay;

  final int dailyChallengeScore;

  final Map<String, GameStats> statsByMode;

  int get level => xp ~/ _xpPerLevel + 1;

  /// How far into the current level the player is, from 0 to 1.
  double get levelProgress => (xp % _xpPerLevel) / _xpPerLevel;

  int get xpToNextLevel => _xpPerLevel - (xp % _xpPerLevel);

  GameStats statsFor(GameMode mode) => statsByMode[mode.id] ?? const GameStats();

  bool hasPlayedDailyChallenge(String today) => dailyChallengeDay == today;

  /// Folds a finished round into the profile: mode stats, XP, and the day
  /// streak (which continues on consecutive days, restarts after a gap, and
  /// stays put when several rounds are played the same day).
  GameProfile afterRound({
    required GameMode mode,
    required String today,
    required String yesterday,
    required int score,
    required int correct,
    required int answered,
    required int earnedXp,
  }) {
    final int streak;
    if (lastPlayedDay == today) {
      streak = dayStreak == 0 ? 1 : dayStreak;
    } else if (lastPlayedDay == yesterday) {
      streak = dayStreak + 1;
    } else {
      streak = 1;
    }

    return copyWith(
      xp: xp + earnedXp,
      dayStreak: streak,
      lastPlayedDay: today,
      statsByMode: {
        ...statsByMode,
        mode.id: statsFor(mode).afterRound(score: score, correct: correct, answered: answered),
      },
    );
  }

  GameProfile withDailyChallenge({required String day, required int score}) {
    return copyWith(dailyChallengeDay: day, dailyChallengeScore: score);
  }

  GameProfile copyWith({
    int? xp,
    int? dayStreak,
    String? lastPlayedDay,
    String? dailyChallengeDay,
    int? dailyChallengeScore,
    Map<String, GameStats>? statsByMode,
  }) {
    return GameProfile(
      xp: xp ?? this.xp,
      dayStreak: dayStreak ?? this.dayStreak,
      lastPlayedDay: lastPlayedDay ?? this.lastPlayedDay,
      dailyChallengeDay: dailyChallengeDay ?? this.dailyChallengeDay,
      dailyChallengeScore: dailyChallengeScore ?? this.dailyChallengeScore,
      statsByMode: statsByMode ?? this.statsByMode,
    );
  }

  /// Combines the profile kept on two devices into one.
  ///
  /// Each counter keeps the larger of the two, and the streak and daily
  /// challenge come from whichever device played last. Rounds played on both
  /// phones while offline don't add up — the larger side wins — but nothing
  /// the player already had is ever taken away, which is what matters for a
  /// record of progress.
  GameProfile mergedWith(GameProfile other) {
    final later = _laterDay(lastPlayedDay, other.lastPlayedDay);
    final int streak;
    if (lastPlayedDay == other.lastPlayedDay) {
      streak = _max(dayStreak, other.dayStreak);
    } else {
      streak = later == lastPlayedDay ? dayStreak : other.dayStreak;
    }

    final challengeDay = _laterDay(dailyChallengeDay, other.dailyChallengeDay);
    final int challengeScore;
    if (dailyChallengeDay == other.dailyChallengeDay) {
      challengeScore = _max(dailyChallengeScore, other.dailyChallengeScore);
    } else {
      challengeScore =
          challengeDay == dailyChallengeDay ? dailyChallengeScore : other.dailyChallengeScore;
    }

    return GameProfile(
      xp: _max(xp, other.xp),
      dayStreak: streak,
      lastPlayedDay: later,
      dailyChallengeDay: challengeDay,
      dailyChallengeScore: challengeScore,
      statsByMode: {
        for (final mode in {...statsByMode.keys, ...other.statsByMode.keys})
          mode: (statsByMode[mode] ?? const GameStats())
              .mergedWith(other.statsByMode[mode] ?? const GameStats()),
      },
    );
  }

  Map<String, dynamic> toJson() => {
        'xp': xp,
        'dayStreak': dayStreak,
        if (lastPlayedDay != null) 'lastPlayedDay': lastPlayedDay,
        if (dailyChallengeDay != null) 'dailyChallengeDay': dailyChallengeDay,
        'dailyChallengeScore': dailyChallengeScore,
        'statsByMode': statsByMode.map((key, value) => MapEntry(key, value.toJson())),
      };

  static GameProfile fromJson(Map<String, dynamic> json) {
    final rawStats = json['statsByMode'];
    final stats = <String, GameStats>{};
    if (rawStats is Map) {
      rawStats.forEach((key, value) {
        if (key is String && value is Map<String, dynamic>) {
          stats[key] = GameStats.fromJson(value);
        }
      });
    }

    return GameProfile(
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      dayStreak: (json['dayStreak'] as num?)?.toInt() ?? 0,
      lastPlayedDay: json['lastPlayedDay'] as String?,
      dailyChallengeDay: json['dailyChallengeDay'] as String?,
      dailyChallengeScore: (json['dailyChallengeScore'] as num?)?.toInt() ?? 0,
      statsByMode: stats,
    );
  }
}

int _max(int a, int b) => a > b ? a : b;

/// The later of two `yyyy-MM-dd` keys, which sort as plain strings.
String? _laterDay(String? a, String? b) {
  if (a == null) return b;
  if (b == null) return a;
  return a.compareTo(b) >= 0 ? a : b;
}

/// The `yyyy-MM-dd` key a day is recorded under. Local time on purpose: the
/// streak should follow the reader's own calendar, not UTC.
String dayKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
