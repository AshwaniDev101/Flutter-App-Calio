import 'package:calio/database/drift/local_database.dart';
import 'package:calio/features/home/viewmodel/food_manager.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

DepositoryFood _catalogFood({
  required String uuid,
  required String name,
  String description = '',
  required double calories,
  double measurementValue = 100,
  String measurementType = 'g',
  double price = 0,
  String currency = '₹',
}) {
  final now = DateTime(2026, 12, 11, 12, 0);
  return DepositoryFood(
    uuid: uuid,
    name: name,
    description: description,
    calories: calories,
    measurementValue: measurementValue,
    measurementType: measurementType,
    price: price,
    currency: currency,
    version: 0,
    createdAt: now,
    updatedAt: now,
    deletedAt: null,
    isHardDeleted: false,
    cloudSyncStatus: 0,
  );
}

ConsumedFoodHistoryEntry _consumedEntry({
  required String uuid,
  String? depositoryFoodId,
  required String name,
  String description = '',
  required double calories,
  required double quantity,
  required DateTime consumedAt,
  double measurementValue = 100,
  String measurementType = 'g',
  double price = 0,
  String currency = '₹',
}) {
  return ConsumedFoodHistoryEntry(
    uuid: uuid,
    depositoryFoodId: depositoryFoodId,
    name: name,
    description: description,
    calories: calories,
    measurementValue: measurementValue,
    measurementType: measurementType,
    price: price,
    currency: currency,
    quantity: quantity,
    consumedAt: consumedAt,
    version: 0,
    createdAt: consumedAt,
    updatedAt: consumedAt,
    deletedAt: null,
    isHardDeleted: false,
    cloudSyncStatus: 0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FoodManager.mergeFoodLists', () {
    final yesterday = DateTime(2026, 12, 10, 14, 0);

    test('deduplicates identical catalog and consumed snapshot items', () {
      final catalog = [
        _catalogFood(uuid: 'food-1', name: '500 kcal', calories: 500),
      ];
      final consumed = [
        _consumedEntry(
          uuid: 'entry-1',
          depositoryFoodId: 'food-1',
          name: '500 kcal',
          calories: 500,
          quantity: 2,
          consumedAt: yesterday,
        ),
      ];

      final merged = FoodManager.mergeFoodLists(catalog, consumed);

      expect(merged.length, 1);
      expect(merged.first.id, 'entry-1');
      expect(merged.first.consumedEntryUuid, 'entry-1');
      expect(merged.first.depositoryFoodId, 'food-1');
      expect(merged.first.calories, 500);
      expect(merged.first.count, 2);
    });

    test('preserves historical 500 kcal snapshot and appends edited 501 kcal catalog item', () {
      final catalog = [
        _catalogFood(uuid: 'food-1', name: '500 kcal', calories: 501),
      ];
      final consumed = [
        _consumedEntry(
          uuid: 'entry-1',
          depositoryFoodId: 'food-1',
          name: '500 kcal',
          calories: 500,
          quantity: 1,
          consumedAt: yesterday,
        ),
      ];

      final merged = FoodManager.mergeFoodLists(catalog, consumed);

      expect(merged.length, 2);

      final snapshotItem = merged[0];
      expect(snapshotItem.consumedEntryUuid, 'entry-1');
      expect(snapshotItem.depositoryFoodId, 'food-1');
      expect(snapshotItem.calories, 500);
      expect(snapshotItem.count, 1);

      final catalogItem = merged[1];
      expect(catalogItem.consumedEntryUuid, isNull);
      expect(catalogItem.depositoryFoodId, 'food-1');
      expect(catalogItem.calories, 501);
      expect(catalogItem.count, 0);
    });

    test('keeps historical items even when catalog is completely replaced (alien list)', () {
      final alienCatalog = [
        _catalogFood(uuid: 'alien-1', name: 'Salad', calories: 150),
      ];
      final consumed = [
        _consumedEntry(
          uuid: 'entry-old',
          depositoryFoodId: 'deleted-food-id',
          name: 'Old Meal',
          calories: 500,
          quantity: 1,
          consumedAt: yesterday,
        ),
        _consumedEntry(
          uuid: 'entry-local',
          depositoryFoodId: null,
          name: 'Custom Past Snack',
          calories: 220,
          quantity: 1,
          consumedAt: yesterday,
        ),
      ];

      final merged = FoodManager.mergeFoodLists(alienCatalog, consumed);

      expect(merged.length, 3);
      expect(merged[0].name, 'Old Meal');
      expect(merged[0].calories, 500);
      expect(merged[1].name, 'Custom Past Snack');
      expect(merged[1].calories, 220);
      expect(merged[2].name, 'Salad');
      expect(merged[2].count, 0);
    });

    test('preserves historical snapshot separately when catalog description changes', () {
      final catalog = [
        _catalogFood(
          uuid: 'food-1',
          name: 'Oats',
          description: 'With chia seeds',
          calories: 300,
        ),
      ];
      final consumed = [
        _consumedEntry(
          uuid: 'entry-1',
          depositoryFoodId: 'food-1',
          name: 'Oats',
          description: 'Plain',
          calories: 300,
          quantity: 1,
          consumedAt: yesterday,
        ),
      ];

      final merged = FoodManager.mergeFoodLists(catalog, consumed);
      expect(merged.length, 2);
      expect(merged[0].description, 'Plain');
      expect(merged[1].description, 'With chia seeds');
    });
  });

  group('ConsumedFoodHistoryDao snapshot preservation', () {
    late LocalDatabase db;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = LocalDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('editing today updates today entry while leaving yesterday snapshot intact', () async {
      final dao = db.consumedFoodHistoryDao;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12, 0);
      final yesterday = today.subtract(const Duration(days: 1));

      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: yesterday,
      );

      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: today,
      );

      await dao.updateTodayConsumedByDepositoryId(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        calories: 501,
        measurementValue: 0,
        measurementType: 'g',
        price: 0,
        currency: '₹',
      );

      final yesterdayEntries = await dao.watchConsumedFoodForDay(yesterday).first;
      final todayEntries = await dao.watchConsumedFoodForDay(today).first;

      expect(yesterdayEntries.single.calories, 500);
      expect(todayEntries.single.calories, 501);

      final yesterdayStats = await dao.watchDayStats(yesterday).first;
      final todayStats = await dao.watchDayStats(today).first;
      expect(yesterdayStats?.calories, 500);
      expect(todayStats?.calories, 501);
    });

    test('soft-deleting today catalog item preserves yesterday consumed history', () async {
      final dao = db.consumedFoodHistoryDao;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12, 0);
      final yesterday = today.subtract(const Duration(days: 1));

      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: yesterday,
      );

      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: today,
      );

      await dao.softDeleteTodayConsumedByDepositoryId('food-500');

      final yesterdayEntries = await dao.watchConsumedFoodForDay(yesterday).first;
      final todayEntries = await dao.watchConsumedFoodForDay(today).first;

      expect(yesterdayEntries.length, 1);
      expect(yesterdayEntries.single.calories, 500);
      expect(todayEntries, isEmpty);
    });

    test('reviving soft-deleted entry refreshes calories to latest value', () async {
      final dao = db.consumedFoodHistoryDao;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12, 0);

      // Add 1 at 500 kcal
      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: today,
      );

      // Decrement to 0 (soft-delete)
      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: -1,
        dateTime: today,
      );

      // Re-add after catalog edit to 501 kcal
      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 501,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: today,
      );

      final todayEntries = await dao.watchConsumedFoodForDay(today).first;
      final todayStats = await dao.watchDayStats(today).first;

      expect(todayEntries.single.calories, 501);
      expect(todayStats?.calories, 501);
    });

    test('past day can hold both 500 kcal snapshot and 501 kcal catalog version independently', () async {
      final dao = db.consumedFoodHistoryDao;
      final yesterday = DateTime(2026, 12, 10, 12, 0);

      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: yesterday,
        softDeleteOnZero: false,
      );

      // Incrementing the edited 501 catalog card creates a distinct snapshot row
      await dao.changeConsumedCount(
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 501,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: yesterday,
        softDeleteOnZero: false,
      );

      final entries = await dao.watchConsumedFoodForDay(yesterday).first;
      final stats = await dao.watchDayStats(yesterday).first;

      expect(entries.length, 2);
      expect(stats?.calories, 1001);

      // Targeting the 500 kcal entry by UUID only increments that row
      final entry500 = entries.firstWhere((e) => e.calories == 500);
      await dao.changeConsumedCount(
        consumedEntryUuid: entry500.uuid,
        depositoryFoodId: 'food-500',
        name: '500 kcal',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: yesterday,
        softDeleteOnZero: false,
      );

      final updatedStats = await dao.watchDayStats(yesterday).first;
      expect(updatedStats?.calories, 1501);
    });

    test('watchYearStats excludes zero-quantity local entries', () async {
      final dao = db.consumedFoodHistoryDao;
      final pastDay = DateTime(2026, 12, 5, 12, 0);

      await dao.insertLocalConsumedFood(
        name: 'Local Edited Zero',
        calories: 300,
        measurementValue: 0,
        measurementType: 'g',
        price: 0,
        currency: '₹',
        quantity: 0,
        dateTime: pastDay,
      );

      final yearStats = await dao.watchYearStats(2026).first;
      expect(yearStats, isEmpty);
    });

    test('upsertConsumedFoodFromCloud updates calories when only calories changed', () async {
      final dao = db.consumedFoodHistoryDao;
      final day = DateTime(2026, 12, 11, 12, 0);

      await dao.upsertConsumedFoodFromCloud({
        'id': 'cloud-uuid-1',
        'depositoryFoodId': 'food-1',
        'name': 'Oats',
        'quantity': 1.0,
        'calories': 500.0,
        'measurementValue': 100.0,
        'measurementType': 'g',
        'price': 0.0,
        'currency': '₹',
        'consumedAt': day.toIso8601String(),
      });

      await dao.upsertConsumedFoodFromCloud({
        'id': 'cloud-uuid-1',
        'depositoryFoodId': 'food-1',
        'name': 'Oats',
        'quantity': 1.0,
        'calories': 501.0,
        'measurementValue': 100.0,
        'measurementType': 'g',
        'price': 0.0,
        'currency': '₹',
        'consumedAt': day.toIso8601String(),
      });

      final entries = await dao.watchConsumedFoodForDay(day).first;
      expect(entries.single.calories, 501.0);
    });

    test('upsertConsumedFoodFromCloud skips empty name and truncates names over 255 chars', () async {
      final dao = db.consumedFoodHistoryDao;
      final day = DateTime(2026, 12, 11, 12, 0);

      await dao.upsertConsumedFoodFromCloud({
        'id': 'cloud-empty-name',
        'name': '   ',
        'quantity': 1.0,
        'calories': 100.0,
        'consumedAt': day.toIso8601String(),
      });

      final longName = 'A' * 300;
      await dao.upsertConsumedFoodFromCloud({
        'id': 'cloud-long-name',
        'name': longName,
        'quantity': 1.0,
        'calories': 200.0,
        'consumedAt': day.toIso8601String(),
      });

      final entries = await dao.watchConsumedFoodForDay(day).first;
      expect(entries.any((e) => e.uuid == 'cloud-empty-name'), isFalse);
      final longEntry = entries.singleWhere((e) => e.uuid == 'cloud-long-name');
      expect(longEntry.name.length, 255);
    });

    test('upsertConsumedFoodFromCloud skips stale remote update older than local updatedAt', () async {
      final dao = db.consumedFoodHistoryDao;
      final day = DateTime(2026, 12, 11, 12, 0);
      final newer = DateTime(2026, 12, 11, 15, 0);
      final older = DateTime(2026, 12, 11, 14, 0);

      await dao.upsertConsumedFoodFromCloud({
        'id': 'cloud-lww-1',
        'name': 'Eggs',
        'quantity': 2.0,
        'calories': 160.0,
        'consumedAt': day.toIso8601String(),
        'updatedAt': newer.toIso8601String(),
      });

      await dao.upsertConsumedFoodFromCloud({
        'id': 'cloud-lww-1',
        'name': 'Eggs',
        'quantity': 1.0,
        'calories': 80.0,
        'consumedAt': day.toIso8601String(),
        'updatedAt': older.toIso8601String(),
      });

      final entries = await dao.watchConsumedFoodForDay(day).first;
      expect(entries.single.calories, 160.0);
      expect(entries.single.quantity, 2.0);
    });

    test('past day decrement to zero soft-deletes untouched catalog items but preserves differing/custom items', () async {
      final dao = db.consumedFoodHistoryDao;
      final depDao = db.depositoryFoodsDao;
      final yesterday = DateTime(2026, 12, 10, 12, 0);

      await depDao.insertOrUpdateDepositoryFood(
        DepositoryFoodsCompanion(
          uuid: const Value('cat-unchanged'),
          name: const Value('Unchanged'),
          calories: const Value(200),
          measurementValue: const Value(100),
          measurementType: const Value('g'),
          price: const Value(0),
          currency: const Value('₹'),
        ),
      );
      await depDao.insertOrUpdateDepositoryFood(
        DepositoryFoodsCompanion(
          uuid: const Value('cat-edited'),
          name: const Value('Edited'),
          calories: const Value(501),
          measurementValue: const Value(0),
          measurementType: const Value('g'),
          price: const Value(0),
          currency: const Value('₹'),
        ),
      );

      // Untouched catalog item logged at 1 -> 0 should soft-delete (no ghost fork)
      await dao.changeConsumedCount(
        depositoryFoodId: 'cat-unchanged',
        name: 'Unchanged',
        itemCalories: 200,
        itemMeasurementValue: 100,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: yesterday,
        softDeleteOnZero: null,
      );
      await dao.changeConsumedCount(
        depositoryFoodId: 'cat-unchanged',
        name: 'Unchanged',
        itemCalories: 200,
        itemMeasurementValue: 100,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: -1,
        dateTime: yesterday,
        softDeleteOnZero: null,
      );

      // Historical 500 kcal snapshot (catalog is 501) decremented 1 -> 0 stays visible at 0
      final oldUuid = await dao.insertLocalConsumedFood(
        depositoryFoodId: 'cat-edited',
        name: 'Edited',
        calories: 500,
        measurementValue: 0,
        measurementType: 'g',
        price: 0,
        currency: '₹',
        quantity: 1,
        dateTime: yesterday,
      );
      await dao.changeConsumedCount(
        consumedEntryUuid: oldUuid,
        depositoryFoodId: 'cat-edited',
        name: 'Edited',
        itemCalories: 500,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: -1,
        dateTime: yesterday,
        softDeleteOnZero: null,
      );

      final entries = await dao.watchConsumedFoodForDay(yesterday).first;
      expect(entries.length, 1);
      expect(entries.single.uuid, oldUuid);
      expect(entries.single.quantity, 0.0);
    });

    test('markAsCloudSynced race guard preserves pending flag when row changes during push', () async {
      final dao = db.consumedFoodHistoryDao;
      final day = DateTime(2026, 12, 11, 12, 0);

      final uuid = await dao.insertLocalConsumedFood(
        name: 'Race Item',
        calories: 100,
        measurementValue: 0,
        measurementType: 'g',
        price: 0,
        currency: '₹',
        quantity: 1,
        dateTime: day,
      );

      final beforePush = await dao.getPendingCloudConsumedFoods();
      final pushedVersion = beforePush.single.version;

      // Simulate user editing/incrementing within the same millisecond while push is in flight
      await dao.changeConsumedCount(
        consumedEntryUuid: uuid,
        name: 'Race Item',
        itemCalories: 100,
        itemMeasurementValue: 0,
        itemMeasurementType: 'g',
        itemPrice: 0,
        itemCurrency: '₹',
        deltaCount: 1,
        dateTime: day,
      );

      await dao.markAsCloudSynced(
        [uuid],
        expectedVersions: {uuid: pushedVersion},
      );

      final stillPending = await dao.getPendingCloudConsumedFoods();
      expect(stillPending.length, 1);
      expect(stillPending.single.quantity, 2.0);
      expect(stillPending.single.cloudSyncStatus, 1);

      // Next sync pushes version 1 and marks it synced cleanly
      await dao.markAsCloudSynced(
        [uuid],
        expectedVersions: {uuid: stillPending.single.version},
      );
      final afterSecondPush = await dao.getPendingCloudConsumedFoods();
      expect(afterSecondPush, isEmpty);
    });

    test('soft-delete/restore/tombstone mutations increment version to guard against stale markAsCloudSynced', () async {
      final dao = db.consumedFoodHistoryDao;
      final day = DateTime(2026, 12, 11, 12, 0);

      final uuid = await dao.insertLocalConsumedFood(
        depositoryFoodId: 'dep-race',
        name: 'Race Entry',
        description: 'v0',
        calories: 120,
        measurementValue: 50,
        measurementType: 'g',
        price: 0,
        currency: '₹',
        quantity: 1,
        dateTime: day,
      );

      final v0 = (await dao.getPendingCloudConsumedFoods()).single.version;

      await dao.deleteFoodStatsForDay(day);
      final afterDayDelete = (await dao.getPendingCloudConsumedFoods()).single;
      expect(afterDayDelete.version, v0 + 1);

      await dao.restoreConsumedFood(uuid);
      final afterRestore = (await dao.getPendingCloudConsumedFoods()).single;
      expect(afterRestore.version, v0 + 2);

      await dao.markAsPendingTombstone([uuid]);
      final afterTombstone = (await dao.getPendingCloudConsumedFoods()).single;
      expect(afterTombstone.version, v0 + 3);

      // Stale markAsCloudSynced for v0 must not clear cloudSyncStatus or delete row
      await dao.markAsCloudSynced([uuid], expectedVersions: {uuid: v0});
      final stillPending = await dao.getPendingCloudConsumedFoods();
      expect(stillPending.length, 1);
      expect(stillPending.single.isHardDeleted, isTrue);
    });
  });

  group('DepositoryFoodsDao sync race guard', () {
    late LocalDatabase db;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = LocalDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('markAsCloudSynced preserves pending flag and tombstones when mutated during push', () async {
      final dao = db.depositoryFoodsDao;

      await dao.insertOrUpdateDepositoryFood(
        DepositoryFoodsCompanion(
          uuid: const Value('dep-1'),
          name: const Value('Oatmeal'),
          description: const Value('Plain'),
          calories: const Value(200),
          measurementValue: const Value(50),
          measurementType: const Value('g'),
          price: const Value(10),
          currency: const Value('₹'),
          cloudSyncStatus: const Value(1),
        ),
      );

      final initial = (await dao.getPendingCloudFoods()).single;
      expect(initial.version, 0);

      // Simulate user editing description while push of version 0 is in flight
      await dao.insertOrUpdateDepositoryFood(
        DepositoryFoodsCompanion(
          uuid: const Value('dep-1'),
          name: const Value('Oatmeal'),
          description: const Value('With berries'),
          calories: const Value(220),
          measurementValue: const Value(50),
          measurementType: const Value('g'),
          price: const Value(10),
          currency: const Value('₹'),
          cloudSyncStatus: const Value(1),
        ),
      );

      await dao.markAsCloudSynced(['dep-1'], expectedVersions: {'dep-1': initial.version});

      final afterEditRace = (await dao.getPendingCloudFoods()).single;
      expect(afterEditRace.description, 'With berries');
      expect(afterEditRace.cloudSyncStatus, 1);
      expect(afterEditRace.version, 1);

      // Simulate hard-delete tombstone while push of version 1 is in flight
      await dao.markAsPendingTombstone(['dep-1']);
      await dao.markAsCloudSynced(['dep-1'], expectedVersions: {'dep-1': afterEditRace.version});

      final pendingTombstone = (await dao.getPendingCloudFoods()).single;
      expect(pendingTombstone.isHardDeleted, isTrue);
      expect(pendingTombstone.cloudSyncStatus, 1);
      expect(pendingTombstone.version, 2);

      // Matching version clears and removes hard-deleted tombstone
      await dao.markAsCloudSynced(['dep-1'], expectedVersions: {'dep-1': pendingTombstone.version});
      expect(await dao.getAllDepositoryFoods(), isEmpty);
    });
  });
}
