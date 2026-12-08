import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/chapter_mark.dart';

/// The `reading_progress` table in Supabase (see
/// `supabase/migrations/20261207000000_reading_progress.sql`). Row-level
/// security there is what keeps each account to its own rows; the
/// `user_id` filters here only say which rows are wanted.
class ReadingProgressRemoteDataSource {
  ReadingProgressRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _table = 'reading_progress';

  /// Supabase answers at most 1000 rows per request by default, and the
  /// Bible has 1189 chapters — so a reader far enough along needs two pages.
  static const _pageSize = 1000;

  /// Rows per write, well below any request-size limit.
  static const _batchSize = 500;

  Future<List<ChapterMark>> fetchAll(String userId) async {
    final marks = <ChapterMark>[];
    for (var from = 0;; from += _pageSize) {
      final rows = await _client
          .from(_table)
          .select('book, chapter, read, updated_at')
          .eq('user_id', userId)
          .order('book')
          .order('chapter')
          .range(from, from + _pageSize - 1);

      for (final row in rows) {
        final updatedAt = DateTime.tryParse(row['updated_at'] as String? ?? '');
        if (updatedAt == null) continue;
        marks.add(ChapterMark(
          book: row['book'] as String,
          chapter: row['chapter'] as int,
          read: row['read'] as bool,
          updatedAt: updatedAt,
        ));
      }
      if (rows.length < _pageSize) return marks;
    }
  }

  Future<void> upsert(String userId, Iterable<ChapterMark> marks) async {
    final rows = [
      for (final mark in marks)
        {
          'user_id': userId,
          'book': mark.book,
          'chapter': mark.chapter,
          'read': mark.read,
          'updated_at': mark.updatedAt.toUtc().toIso8601String(),
        },
    ];
    for (var start = 0; start < rows.length; start += _batchSize) {
      final end = (start + _batchSize).clamp(0, rows.length);
      await _client.from(_table).upsert(
            rows.sublist(start, end),
            onConflict: 'user_id,book,chapter',
          );
    }
  }
}
