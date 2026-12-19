import 'package:calio/database/shared_preference/sync_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SyncPreferences', () {
    test('stores cursors scoped per user and collection', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final syncPrefs = SyncPreferences(prefs);

      expect(syncPrefs.getLastSyncTime('user-a', 'food_list'), 0);
      expect(syncPrefs.getLastSyncTime('user-b', 'food_list'), 0);

      await syncPrefs.setLastSyncTime('user-a', 'food_list', 1000);
      await syncPrefs.setLastSyncTime('user-a', 'food_consumed_list', 2000);
      await syncPrefs.setLastSyncTime('user-b', 'food_list', 3000);

      expect(syncPrefs.getLastSyncTime('user-a', 'food_list'), 1000);
      expect(syncPrefs.getLastSyncTime('user-a', 'food_consumed_list'), 2000);
      expect(syncPrefs.getLastSyncTime('user-b', 'food_list'), 3000);

      await syncPrefs.clearForUser('user-a');

      expect(syncPrefs.getLastSyncTime('user-a', 'food_list'), 0);
      expect(syncPrefs.getLastSyncTime('user-a', 'food_consumed_list'), 0);
      expect(syncPrefs.getLastSyncTime('user-b', 'food_list'), 3000);
    });

    test('computeWatermark subtracts safety buffer and clamps at zero', () {
      const start = 120000;
      expect(
        SyncPreferences.computeWatermark(start),
        start - SyncPreferences.defaultSafetyBuffer.inMilliseconds,
      );
      expect(
        SyncPreferences.computeWatermark(5000),
        0,
      );
    });
  });
}
