import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/utils/content_id.dart';
import '../../domain/entities/lesson.dart';

const _assetPath = 'assets/data/lessons.json';

class LessonLocalDataSource {
  Future<List<Lesson>> loadAll() async {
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
          .indexed
          .map((entry) {
            final (index, json) = entry;
            final title = json['title'] as String;
            final date = json['date'] as String;
            return Lesson(
              // The bundled JSON carries no id of its own, so it is derived
              // here — the one place that knows both the raw record and its
              // position in the file.
              id: json['id'] as String? ??
                  contentId(date: date, title: title, index: index),
              title: title,
              reference: json['reference'] as String,
              date: date,
              points: (json['points'] as List<dynamic>).cast<String>(),
              centralTruth: json['centralTruth'] as String?,
            );
          })
          .toList();
    } catch (e) {
      throw ContentParseException(_assetPath, e);
    }
  }
}
