import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

/// Persists per-user, per-collection Firestore **server** sync watermarks so
/// incremental pulls only fetch documents modified since the last observed
/// server `lastUpdatedAt` timestamp (immune to client clock skew).
class SyncPreferences {
  static const String _keyPrefix = 'cloud_sync_cursor_';
  static const String _keyLastBoundUid = 'cloud_sync_last_bound_uid';
  static const String _keyLastSuccessPrefix = 'cloud_sync_last_success_';
  static const String _keyLastCompactionPrefix = 'cloud_sync_last_compaction_';

  /// Tombstones older than this window may be compacted from Firestore.
  /// Devices offline longer than [tombstoneTtl] automatically perform a full pull.
  static const Duration tombstoneTtl = Duration(days: 90);

  /// Minimum interval between automatic remote tombstone compaction passes.
  static const Duration tombstoneCompactionInterval = Duration(days: 7);

  final SharedPreferences _prefs;

  SyncPreferences(this._prefs);

  String _cursorKey(String uid, String collectionName) => '$_keyPrefix${uid}_$collectionName';
  String _lastSuccessKey(String uid) => '$_keyLastSuccessPrefix$uid';
  String _lastCompactionKey(String uid) => '$_keyLastCompactionPrefix$uid';

  /// Returns the last observed server watermark in epoch ms, or `0` if unset.
  int getLastSyncTime(String uid, String collectionName) {
    return _prefs.getInt(_cursorKey(uid, collectionName)) ?? 0;
  }

  Future<bool> setLastSyncTime(String uid, String collectionName, int epochMs) {
    return _prefs.setInt(_cursorKey(uid, collectionName), math.max(0, epochMs));
  }

  /// Monotonically advances the stored server cursor to [serverEpochMs].
  /// Returns the resulting stored cursor value.
  Future<int> advanceLastSyncTime(
    String uid,
    String collectionName,
    int? serverEpochMs,
  ) async {
    final current = getLastSyncTime(uid, collectionName);
    if (serverEpochMs == null || serverEpochMs <= current) {
      return current;
    }
    await setLastSyncTime(uid, collectionName, serverEpochMs);
    return serverEpochMs;
  }

  String? get lastBoundUserId => _prefs.getString(_keyLastBoundUid);

  Future<bool> setLastBoundUserId(String? uid) {
    if (uid == null || uid.isEmpty) {
      return _prefs.remove(_keyLastBoundUid);
    }
    return _prefs.setString(_keyLastBoundUid, uid);
  }

  int getLastSuccessfulSyncMs(String uid) => _prefs.getInt(_lastSuccessKey(uid)) ?? 0;

  Future<bool> setLastSuccessfulSyncMs(String uid, int epochMs) {
    return _prefs.setInt(_lastSuccessKey(uid), math.max(0, epochMs));
  }

  int getLastCompactionMs(String uid) => _prefs.getInt(_lastCompactionKey(uid)) ?? 0;

  Future<bool> setLastCompactionMs(String uid, int epochMs) {
    return _prefs.setInt(_lastCompactionKey(uid), math.max(0, epochMs));
  }

  bool isCursorExpired(String uid, String collectionName, {int? nowEpochMs}) {
    final cursor = getLastSyncTime(uid, collectionName);
    if (cursor <= 0) return false;
    final now = nowEpochMs ?? DateTime.now().millisecondsSinceEpoch;
    return now - cursor > tombstoneTtl.inMilliseconds;
  }

  Future<void> clearForUser(String uid) async {
    final userPrefix = '$_keyPrefix${uid}_';
    final keys = _prefs.getKeys().where((k) => k.startsWith(userPrefix)).toList();
    for (final key in keys) {
      await _prefs.remove(key);
    }
    await _prefs.remove(_lastSuccessKey(uid));
    await _prefs.remove(_lastCompactionKey(uid));
  }
}
