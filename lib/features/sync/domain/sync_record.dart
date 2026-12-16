/// One thing the app keeps in step between the device and the account: a
/// note, a saved item, a prepared service...
///
/// [data] is the record exactly as the feature stores it, as JSON; `null`
/// means it was deleted. A deletion is kept as a record of its own (a
/// "tombstone") so that the other devices delete it too, rather than seeing
/// it missing from the account and sending it straight back.
class SyncRecord {
  const SyncRecord({required this.key, required this.data, required this.updatedAt});

  final String key;
  final Map<String, dynamic>? data;

  /// When the change was made, by the clock of the device that made it.
  final DateTime updatedAt;

  bool get isDeleted => data == null;
}

/// What the device remembers about a record beyond the record itself: when
/// it last changed here, and whether that change was deleting it.
///
/// Kept apart from the features' own storage so none of them has to grow a
/// timestamp or keep deleted entries around.
class LedgerEntry {
  const LedgerEntry({required this.updatedAt, this.deleted = false});

  final DateTime updatedAt;
  final bool deleted;

  Map<String, dynamic> toJson() => {
        't': updatedAt.toUtc().toIso8601String(),
        if (deleted) 'd': true,
      };

  static LedgerEntry? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final time = DateTime.tryParse(json['t'] as String? ?? '');
    if (time == null) return null;
    return LedgerEntry(updatedAt: time, deleted: json['d'] == true);
  }
}

/// A record as the device holds it right now, before it is compared with the
/// account.
///
/// [fallbackTime] stands in for when it changed if the ledger has never seen
/// it — data written before syncing existed. The feature's own date (when a
/// note was written, an item saved) is the best guess there is.
class LocalRecord {
  const LocalRecord(this.data, this.fallbackTime);

  final Map<String, dynamic> data;
  final DateTime fallbackTime;
}

/// When a single-record setting chosen before syncing existed is taken to
/// have changed. Far in the past, so anything changed since wins over it,
/// but after the year-2000 stamp an older build of the sync may have used
/// for untouched defaults.
final legacyChoiceTime = DateTime.utc(2000, 1, 2);

/// Combines two versions of the same record that both changed, for records
/// where taking the newer one would lose something (the games profile: XP
/// earned on two phones should add up, not replace each other).
typedef RecordMerge = Map<String, dynamic> Function(
  Map<String, dynamic> local,
  Map<String, dynamic> remote,
);

/// The outcome of bringing the device and the account in line.
class Reconciliation {
  const Reconciliation({
    required this.live,
    required this.ledger,
    required this.toPush,
    required this.localChanged,
  });

  /// Every record the device should now hold, by key.
  final Map<String, Map<String, dynamic>> live;

  /// The device's ledger after the merge.
  final Map<String, LedgerEntry> ledger;

  /// What the account is missing or has an older version of.
  final List<SyncRecord> toPush;

  /// Whether [live] differs from what the device held — if not, the feature
  /// has nothing to redraw.
  final bool localChanged;
}

/// Brings [local] (with its [ledger]) and [remote] in line: for each record,
/// the most recent change wins, wherever it was made, deletions included.
///
/// Pure, so the rules can be tested without a device or a server.
Reconciliation reconcileRecords({
  required Map<String, LocalRecord> local,
  required Map<String, LedgerEntry> ledger,
  required Iterable<SyncRecord> remote,
  RecordMerge? merge,
  DateTime? now,
}) {
  final remoteByKey = {for (final record in remote) record.key: record};
  final keys = {...local.keys, ...ledger.keys, ...remoteByKey.keys};

  final live = <String, Map<String, dynamic>>{};
  final nextLedger = <String, LedgerEntry>{};
  final toPush = <SyncRecord>[];
  var localChanged = false;

  for (final key in keys) {
    final mine = _localVersion(key, local[key], ledger[key]);
    final theirs = remoteByKey[key];

    if (mine == null && theirs == null) continue;

    SyncRecord winner;
    if (theirs == null) {
      winner = mine!;
      toPush.add(mine);
    } else if (mine == null) {
      winner = theirs;
    } else if (merge != null &&
        !mine.isDeleted &&
        !theirs.isDeleted &&
        !jsonEquals(mine.data, theirs.data)) {
      final merged = merge(mine.data!, theirs.data!);
      if (jsonEquals(merged, theirs.data)) {
        winner = theirs;
      } else {
        final stamp = now ?? DateTime.now();
        final latest = theirs.updatedAt.isAfter(mine.updatedAt) ? theirs.updatedAt : mine.updatedAt;
        // Never older than either side, or the server would ignore it.
        winner = SyncRecord(
          key: key,
          data: merged,
          updatedAt: stamp.isAfter(latest) ? stamp : latest.add(const Duration(milliseconds: 1)),
        );
        toPush.add(winner);
      }
    } else if (mine.updatedAt.isAfter(theirs.updatedAt)) {
      winner = mine;
      toPush.add(mine);
    } else {
      // The account's is newer, or they tie — the account is what every
      // other device sees, so it settles a tie.
      winner = theirs;
    }

    nextLedger[key] = LedgerEntry(updatedAt: winner.updatedAt, deleted: winner.isDeleted);
    if (!winner.isDeleted) live[key] = winner.data!;

    final before = local[key]?.data;
    if (winner.isDeleted ? before != null : !jsonEquals(before, winner.data)) {
      localChanged = true;
    }
  }

  return Reconciliation(
    live: live,
    ledger: nextLedger,
    toPush: toPush,
    localChanged: localChanged,
  );
}

SyncRecord? _localVersion(String key, LocalRecord? record, LedgerEntry? entry) {
  if (record != null) {
    return SyncRecord(
      key: key,
      data: record.data,
      updatedAt: entry?.updatedAt ?? record.fallbackTime,
    );
  }
  if (entry != null && entry.deleted) {
    return SyncRecord(key: key, data: null, updatedAt: entry.updatedAt);
  }
  // In the ledger as live but no longer on the device: the feature dropped
  // it without saying so. Nothing to claim either way — the account decides.
  return null;
}

/// Deep equality for decoded JSON. The account stores records as `jsonb`,
/// which does not keep key order, so comparing encoded strings would see a
/// change where there is none.
bool jsonEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !jsonEquals(a[key], b[key])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!jsonEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is num && b is num) return a == b;
  return a == b;
}
