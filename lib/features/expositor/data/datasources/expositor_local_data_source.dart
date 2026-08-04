import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/utils/content_id.dart';
import '../../domain/entities/expositor_class.dart';

const _assetPath = 'assets/data/expositor_classes.json';

class ExpositorLocalDataSource {
  Future<List<ExpositorClass>> loadAll() async {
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
            return ExpositorClass(
              // The bundled JSON carries no id of its own, so it is derived
              // here — the one place that knows both the raw record and its
              // position in the file.
              id: json['id'] as String? ??
                  contentId(date: date, title: title, index: index),
              title: title,
              date: date,
              classReading: json['classReading'] as String,
              goldenText: json['goldenText'] as String,
              centralTruth: json['centralTruth'] as String,
              points: (json['points'] as List<dynamic>).cast<String>(),
            );
          })
          .toList();
    } catch (e) {
      throw ContentParseException(_assetPath, e);
    }
  }
}
