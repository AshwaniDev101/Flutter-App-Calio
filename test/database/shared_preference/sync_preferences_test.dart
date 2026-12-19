import 'package:calio/database/shared_preference/sync_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SyncPreferences', () {
    test('stores server cursors scoped per user and collection', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final syncPrefs = SyncPreferences(prefs);

      expect(syncPrefs.getLastSyncTime('user-a', 'food_list'), 0);
      expect(syncPrefs.getLastSyncTime('user-b', 'food_list'), 0);

      await syncPrefs.setLastSyncTime('user-a', 'food_list', 1000);
      await syncPrefs.setLastSyncTime('user-a', 'food_consumed_list', 2000);
      await syncPrefs.setLastSyncTime('user-b', 'food_list', 3000);
      await syncPrefs.setLastSuccessfulSyncMs('user-a', 4000);
      await syncPrefs.setLastCompactionMs('user-a', 5000);

      expect(syncPrefs.getLastSyncTime('user-a', 'food_list'), 1000);
      expect(syncPrefs.getLastSyncTime('user-a', 'food_consumed_list'), 2000);
      expect(syncPrefs.getLastSyncTime('user-b', 'food_list'), 3000);
      expect(syncPrefs.getLastSuccessfulSyncMs('user-a'), 4000);
      expect(syncPrefs.getLastCompactionMs('user-a'), 5000);

      await syncPrefs.clearForUser('user-a');

      expect(syncPrefs.getLastSyncTime('user-a', 'food_list'), 0);
      expect(syncPrefs.getLastSyncTime('user-a', 'food_consumed_list'), 0);
      expect(syncPrefs.getLastSuccessfulSyncMs('user-a'), 0);
      expect(syncPrefs.getLastCompactionMs('user-a'), 0);
      expect(syncPrefs.getLastSyncTime('user-b', 'food_list'), 3000);
    });

    test('advanceLastSyncTime advances monotonically and ignores null/older values', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final syncPrefs = SyncPreferences(prefs);

      expect(await syncPrefs.advanceLastSyncTime('user-a', 'food_list', null), 0);
      expect(await syncPrefs.advanceLastSyncTime('user-a', 'food_list', 5000), 5000);
      expect(await syncPrefs.advanceLastSyncTime('user-a', 'food_list', 3000), 5000);
      expect(await syncPrefs.advanceLastSyncTime('user-a', 'food_list', null), 5000);
      expect(await syncPrefs.advanceLastSyncTime('user-a', 'food_list', 9000), 9000);
      expect(syncPrefs.getLastSyncTime('user-a', 'food_list'), 9000);
    });

    test('tracks lastBoundUserId and detects expired cursors past tombstone TTL', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final syncPrefs = SyncPreferences(prefs);

      expect(syncPrefs.lastBoundUserId, isNull);
      await syncPrefs.setLastBoundUserId('uid-1');
      expect(syncPrefs.lastBoundUserId, 'uid-1');
      await syncPrefs.setLastBoundUserId(null);
      expect(syncPrefs.lastBoundUserId, isNull);

      final now = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
      expect(syncPrefs.isCursorExpired('uid-1', 'food_list', nowEpochMs: now), isFalse);

      final freshCursor = now - const Duration(days: 30).inMilliseconds;
      await syncPrefs.setLastSyncTime('uid-1', 'food_list', freshCursor);
      expect(syncPrefs.isCursorExpired('uid-1', 'food_list', nowEpochMs: now), isFalse);

      final expiredCursor = now - const Duration(days: 91).inMilliseconds;
      await syncPrefs.setLastSyncTime('uid-1', 'food_list', expiredCursor);
      expect(syncPrefs.isCursorExpired('uid-1', 'food_list', nowEpochMs: now), isTrue);
    });
  });
}
