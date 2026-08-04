import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/errors/app_exceptions.dart';
import '../../domain/entities/hymn.dart';

const _assetPath = 'assets/data/hymns.json';

class HymnLocalDataSource {
  Future<List<Hymn>> loadAll() async {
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
          .map((json) => Hymn(
                number: json['number'] as int,
                title: json['title'] as String,
                verses: (json['verses'] as List<dynamic>).cast<String>(),
              ))
          .toList();
    } catch (e) {
      throw ContentParseException(_assetPath, e);
    }
  }
}
