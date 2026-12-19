import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

/// Persists per-user, per-collection Firestore sync watermarks so incremental
/// pulls only fetch documents modified since the last successful sync.
class SyncPreferences {
  static const String _keyPrefix = 'cloud_sync_cursor_';

  /// Subtracted from the sync start timestamp to absorb minor clock skew and
  /// in-flight Firestore server-timestamp commits.
  static const Duration defaultSafetyBuffer = Duration(seconds: 60);

  final SharedPreferences _prefs;

  SyncPreferences(this._prefs);

  String _key(String uid, String collectionName) => '$_keyPrefix${uid}_$collectionName';

  /// Returns the last sync cursor in epoch milliseconds, or `0` if none is stored.
  int getLastSyncTime(String uid, String collectionName) {
    return _prefs.getInt(_key(uid, collectionName)) ?? 0;
  }

  Future<bool> setLastSyncTime(String uid, String collectionName, int epochMs) {
    return _prefs.setInt(_key(uid, collectionName), math.max(0, epochMs));
  }

  /// Computes a conservative watermark timestamp from [syncStartEpochMs].
  static int computeWatermark(
    int syncStartEpochMs, {
    Duration safetyBuffer = defaultSafetyBuffer,
  }) {
    return math.max(0, syncStartEpochMs - safetyBuffer.inMilliseconds);
  }

  Future<void> clearForUser(String uid) async {
    final userPrefix = '$_keyPrefix${uid}_';
    final keys = _prefs.getKeys().where((k) => k.startsWith(userPrefix)).toList();
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }
}
