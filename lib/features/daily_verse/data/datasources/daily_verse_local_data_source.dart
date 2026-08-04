import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/errors/app_exceptions.dart';
import '../../domain/entities/daily_verse.dart';

const _assetPath = 'assets/data/daily_verses.json';

class DailyVerseLocalDataSource {
  Future<List<DailyVerse>> loadAll() async {
    final String raw;
    try {
      raw = await rootBundle.loadString(_assetPath);
    } catch (e) {
      throw AssetLoadException(_assetPath, e);
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .cast<Map<String, dynamic>>()
          .map((json) => DailyVerse(
                text: json['text'] as String,
                reference: json['reference'] as String,
              ))
          .toList();
    } catch (e) {
      throw ContentParseException(_assetPath, e);
    }
  }
}
