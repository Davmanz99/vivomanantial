import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/sync_record.dart';

/// The `user_records` table in Supabase (see
/// `supabase/migrations/20261211000000_user_records.sql`). Row-level
/// security there keeps each account to its own rows; the `user_id` filters
/// here only say which rows are wanted.
class UserRecordsRemoteDataSource {
  UserRecordsRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _table = 'user_records';
  static const _pageSize = 1000;

  /// Rows per write. Records can be a whole prepared service, so smaller
  /// batches than the reading progress uses.
  static const _batchSize = 100;

  Future<List<SyncRecord>> fetchAll(String userId, String kind) async {
    final records = <SyncRecord>[];
    for (var from = 0;; from += _pageSize) {
      final rows = await _client
          .from(_table)
          .select('key, data, updated_at')
          .eq('user_id', userId)
          .eq('kind', kind)
          .order('key')
          .range(from, from + _pageSize - 1);

      for (final row in rows) {
        final updatedAt = DateTime.tryParse(row['updated_at'] as String? ?? '');
        final data = row['data'];
        if (updatedAt == null) continue;
        records.add(SyncRecord(
          key: row['key'] as String,
          data: data is Map<String, dynamic> ? data : null,
          updatedAt: updatedAt,
        ));
      }
      if (rows.length < _pageSize) return records;
    }
  }

  Future<void> upsert(String userId, String kind, Iterable<SyncRecord> records) async {
    final rows = [
      for (final record in records)
        {
          'user_id': userId,
          'kind': kind,
          'key': record.key,
          'data': record.data,
          'updated_at': record.updatedAt.toUtc().toIso8601String(),
        },
    ];
    for (var start = 0; start < rows.length; start += _batchSize) {
      final end = (start + _batchSize).clamp(0, rows.length);
      await _client.from(_table).upsert(
            rows.sublist(start, end),
            onConflict: 'user_id,kind,key',
          );
    }
  }
}
