import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/game_profile.dart';

const _profileKey = 'games_profile';

/// Persists the player's XP, streak and per-mode records as a single JSON
/// blob, so finishing a round can never leave half the record written.
class GameProfileLocalDataSource {
  GameProfileLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  GameProfile read() {
    final raw = _prefs.getString(_profileKey);
    if (raw == null) return const GameProfile();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const GameProfile();
      return GameProfile.fromJson(decoded);
    } on FormatException {
      // A corrupt record costs the player their history, but keeping the
      // games playable matters more than failing loudly over a score.
      return const GameProfile();
    }
  }

  Future<void> write(GameProfile profile) =>
      _prefs.setString(_profileKey, jsonEncode(profile.toJson()));
}
