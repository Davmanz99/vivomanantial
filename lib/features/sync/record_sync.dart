import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../auth/presentation/providers/auth_providers.dart';
import '../settings/presentation/providers/settings_providers.dart';
import 'account_signal.dart';
import 'data/user_records_remote_data_source.dart';
import 'domain/sync_record.dart';

/// Keeps one kind of record ('note', 'saved'...) in step with the account.
///
/// The feature keeps storing its data exactly as before; this only adds a
/// ledger beside it (when each record last changed, and which were deleted)
/// and talks to the server. Everything works with no account and no
/// network: changes are recorded locally and sent at the next sync.
class RecordSync {
  RecordSync({
    required SharedPreferences prefs,
    required this.kind,
    UserRecordsRemoteDataSource? remote,
    void Function(String kind)? announce,
  })  : _prefs = prefs,
        _remote = remote,
        _announce = announce;

  final SharedPreferences _prefs;
  final UserRecordsRemoteDataSource? _remote;
  final String kind;

  /// Called once a change made here has reached the account.
  final void Function(String kind)? _announce;

  Map<String, LedgerEntry>? _ledger;
  DateTime? _lastSync;
  Future<void>? _running;
  bool _again = false;

  /// Absent in a build without a backend.
  bool get canSync => _remote != null;

  String get _ledgerKey => 'sync_ledger_$kind';

  Map<String, LedgerEntry> get ledger => _ledger ??= _readLedger();

  /// Whether this record has ever changed since syncing existed — used to
  /// tell a record the reader made from a placeholder the app made for them.
  bool isTracked(String key) => ledger.containsKey(key);

  Map<String, LedgerEntry> _readLedger() {
    final raw = _prefs.getString(_ledgerKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (LedgerEntry.tryFromJson(entry.value) case final value?) entry.key as String: value,
      };
    } on FormatException {
      return {};
    }
  }

  Future<void> _writeLedger(Map<String, LedgerEntry> ledger) {
    _ledger = ledger;
    return _prefs.setString(
      _ledgerKey,
      jsonEncode({for (final entry in ledger.entries) entry.key: entry.value.toJson()}),
    );
  }

  /// Notes changes the feature just made, and sends them to [userId]'s
  /// account if someone is signed in. Never throws: if the send fails, the
  /// next sync finds the device ahead and sends them then.
  Future<void> recordChanges({
    Map<String, Map<String, dynamic>> upserts = const {},
    Iterable<String> deletes = const [],
    String? userId,
  }) async {
    if (upserts.isEmpty && deletes.isEmpty) return;
    final now = DateTime.now();
    final records = [
      for (final entry in upserts.entries)
        SyncRecord(key: entry.key, data: entry.value, updatedAt: now),
      for (final key in deletes) SyncRecord(key: key, data: null, updatedAt: now),
    ];

    await _writeLedger({
      ...ledger,
      for (final record in records)
        record.key: LedgerEntry(updatedAt: now, deleted: record.isDeleted),
    });

    final remote = _remote;
    if (userId == null || remote == null) return;
    try {
      await remote.upsert(userId, kind, records);
      _announce?.call(kind);
    } catch (error) {
      debugPrint('No se pudo enviar "$kind": $error');
    }
  }

  /// Brings the device and [userId]'s account in line.
  ///
  /// [snapshot] is read *after* the account answers, so anything the reader
  /// changed while waiting is part of the merge; [apply] is then called in
  /// the same breath with what the device should hold, only if it changed.
  /// With [force] false, skips a sync done a moment ago.
  Future<void> sync(
    String userId, {
    required Map<String, LocalRecord> Function() snapshot,
    required void Function(Map<String, Map<String, dynamic>> live) apply,
    RecordMerge? merge,
    bool force = true,
  }) {
    final last = _lastSync;
    if (!force && last != null && DateTime.now().difference(last) < const Duration(seconds: 10)) {
      return Future.value();
    }
    // One at a time: two overlapping syncs would each push what the other
    // is about to fetch. One asked for meanwhile runs right after, because
    // the one under way may have read the account before the change.
    if (_running case final running?) {
      _again = _again || force;
      return running;
    }
    return _running = _syncUntilSettled(userId, snapshot, apply, merge)
        .whenComplete(() => _running = null);
  }

  Future<void> _syncUntilSettled(
    String userId,
    Map<String, LocalRecord> Function() snapshot,
    void Function(Map<String, Map<String, dynamic>> live) apply,
    RecordMerge? merge,
  ) async {
    do {
      _again = false;
      await _sync(userId, snapshot, apply, merge);
    } while (_again);
  }

  Future<void> _sync(
    String userId,
    Map<String, LocalRecord> Function() snapshot,
    void Function(Map<String, Map<String, dynamic>> live) apply,
    RecordMerge? merge,
  ) async {
    final remote = _remote;
    if (remote == null) return;
    try {
      final fromAccount = await remote.fetchAll(userId, kind);
      final result = reconcileRecords(
        local: snapshot(),
        ledger: ledger,
        remote: fromAccount,
        merge: merge,
      );
      if (result.localChanged) apply(result.live);
      await _writeLedger(result.ledger);
      if (result.toPush.isNotEmpty) await remote.upsert(userId, kind, result.toPush);
      _lastSync = DateTime.now();
    } catch (error) {
      debugPrint('No se pudo sincronizar "$kind": $error');
    }
  }
}

final recordSyncProvider = Provider.family<RecordSync, String>((ref, kind) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return RecordSync(
    prefs: prefs,
    kind: kind,
    remote: ref.watch(supabaseReadyProvider)
        ? UserRecordsRemoteDataSource(Supabase.instance.client)
        : null,
    announce: (kind) => ref.read(accountSignalProvider)?.announce(kind),
  );
});

/// Bumped when the app comes back to the foreground, so every synced
/// feature picks up what the reader did on another device meanwhile.
final syncTriggerProvider = StateProvider<int>((ref) => 0);

/// What a feature's controller mixes in to keep its records in step with
/// the account. The controller says what its records are ([syncSnapshot])
/// and how to take them back ([syncApply]); this does the rest.
mixin SyncedRecords<S> on Notifier<S> {
  bool _syncDisposed = false;

  /// The kind of record, as the `user_records` table names it.
  String get syncKind;

  /// For records where the newer version shouldn't simply win.
  RecordMerge? get syncMerge => null;

  /// Every record the device holds now, by key.
  Map<String, LocalRecord> syncSnapshot();

  /// Replaces the device's records with [live] — without calling
  /// [syncChanged], since these came from the account.
  void syncApply(Map<String, Map<String, dynamic>> live);

  RecordSync get recordSync => ref.read(recordSyncProvider(syncKind));

  /// Call from `build`: syncs on launch when signed in, on signing in, when
  /// the app returns to the foreground, and when another device says it
  /// changed something.
  void watchAccount() {
    _syncDisposed = false;
    ref.onDispose(() => _syncDisposed = true);
    ref.listen(authUserProvider, (previous, next) {
      if (next != null && next.id != previous?.id) unawaited(_syncNow(force: true));
    }, fireImmediately: true);
    ref.listen(syncTriggerProvider, (_, __) => unawaited(_syncNow(force: false)));
    ref.listen(remoteChangeProvider(syncKind), (_, __) => unawaited(_syncNow(force: true)));
  }

  Future<void> _syncNow({required bool force}) async {
    final user = ref.read(authUserProvider);
    if (user == null) return;
    final sync = recordSync;
    if (!sync.canSync) return;
    await sync.sync(
      user.id,
      snapshot: syncSnapshot,
      apply: (live) {
        if (!_syncDisposed) syncApply(live);
      },
      merge: syncMerge,
      force: force,
    );
  }

  /// Call after every change the reader makes.
  void syncChanged({
    Map<String, Map<String, dynamic>> upserts = const {},
    Iterable<String> deletes = const [],
  }) {
    unawaited(recordSync.recordChanges(
      upserts: upserts,
      deletes: deletes,
      userId: ref.read(authUserProvider)?.id,
    ));
  }
}
