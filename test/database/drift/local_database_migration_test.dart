import 'package:calio/core/config/calorie_config.dart';
import 'package:calio/database/drift/calorie_goal_history/calorie_goal_history_dao.dart';
import 'package:calio/database/drift/local_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late LocalDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = LocalDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('LocalDatabase creation & schema', () {
    test('seeds baseline calorie goal rule on fresh creation and reports no user data', () async {
      final rules = await db.calorieGoalHistoryDao.getAllRules();
      expect(rules, isNotEmpty);
      expect(
        rules.any((r) => r.effectiveDate == CalorieGoalHistoryDao.baselineEffectiveDate),
        isTrue,
      );
      expect(await db.hasAnyUserData(), isFalse);
      expect(db.schemaVersion, 1);
    });

    test('creates idx_depository_foods_sync index on fresh DB', () async {
      final freshIdx = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_depository_foods_sync'",
      ).get();
      expect(freshIdx, hasLength(1));
    });

    test('clearAllUserData removes user records and re-seeds baseline goal rule', () async {
      await db.into(db.depositoryFoods).insert(
            DepositoryFoodsCompanion.insert(
              uuid: const Value('dep-1'),
              name: 'Apple',
            ),
          );
      await db.into(db.consumedFoodHistory).insert(
            ConsumedFoodHistoryCompanion.insert(
              uuid: const Value('con-1'),
              name: 'Apple',
              quantity: const Value(1.0),
              consumedAt: Value(DateTime(2026, 12, 1)),
            ),
          );
      await db.calorieGoalHistoryDao.upsertRule(
        effectiveDate: '2026-12-01',
        config: const CalorieConfig(
          tick1: 1500,
          tick2: 2000,
          tick3: 2500,
          maxCalories: 3000,
        ),
      );

      expect(await db.hasAnyUserData(), isTrue);

      await db.clearAllUserData();

      expect(await db.select(db.depositoryFoods).get(), isEmpty);
      expect(await db.select(db.consumedFoodHistory).get(), isEmpty);
      final rules = await db.calorieGoalHistoryDao.getAllRules();
      expect(rules, hasLength(1));
      expect(rules.single.effectiveDate, CalorieGoalHistoryDao.baselineEffectiveDate);
      expect(await db.hasAnyUserData(), isFalse);
    });
  });

  group('True Last-Write-Wins conflict rules', () {
    test('upsertConsumedFoodFromCloud prefers server lastUpdatedAt and persists version', () async {
      final dao = db.consumedFoodHistoryDao;
      final day = DateTime(2026, 12, 11, 12, 0);

      await dao.upsertConsumedFoodFromCloud({
        'id': 'server-ts-1',
        'name': 'Rice',
        'quantity': 1.0,
        'calories': 200.0,
        'consumedAt': day.toIso8601String(),
        'updatedAt': '2026-12-11T15:00:00.000',
        'lastUpdatedAt': '2026-12-11T13:00:00.000',
        'version': 2,
      });

      // Stale client updatedAt in the future should lose to newer server lastUpdatedAt
      await dao.upsertConsumedFoodFromCloud({
        'id': 'server-ts-1',
        'name': 'Rice',
        'quantity': 2.0,
        'calories': 400.0,
        'consumedAt': day.toIso8601String(),
        'updatedAt': '2026-12-11T16:00:00.000',
        'lastUpdatedAt': '2026-12-11T12:00:00.000',
        'version': 1,
      });

      var entries = await dao.watchConsumedFoodForDay(day).first;
      expect(entries.single.quantity, 1.0);
      expect(entries.single.version, 2);

      // Tombstone with newer server lastUpdatedAt soft-deletes and persists version
      await dao.upsertConsumedFoodFromCloud({
        'id': 'server-ts-1',
        'isHardDeleted': true,
        'lastUpdatedAt': '2026-12-11T14:00:00.000',
        'version': 3,
      });

      entries = await dao.watchConsumedFoodForDay(day).first;
      expect(entries, isEmpty);

      final allPendingCheck = await db.select(db.consumedFoodHistory).get();
      final row = allPendingCheck.singleWhere((r) => r.uuid == 'server-ts-1');
      expect(row.isHardDeleted, isTrue);
      expect(row.version, 3);
      expect(row.quantity, 0.0);
    });

    test('consumed food dirty local row loses to newer remote and beats older remote', () async {
      final dao = db.consumedFoodHistoryDao;
      final day = DateTime(2026, 12, 11, 12, 0);
      final localTime = DateTime(2026, 12, 11, 10, 0);

      await db.into(db.consumedFoodHistory).insert(
            ConsumedFoodHistoryCompanion.insert(
              uuid: const Value('lww-con-1'),
              name: 'Oats',
              quantity: const Value(1.0),
              calories: const Value(150.0),
              consumedAt: Value(day),
              updatedAt: Value(localTime),
              cloudSyncStatus: const Value(1),
            ),
          );

      // Older remote edit must NOT overwrite dirty local row
      await dao.upsertConsumedFoodFromCloud({
        'id': 'lww-con-1',
        'name': 'Oats Old',
        'quantity': 5.0,
        'calories': 750.0,
        'consumedAt': day.toIso8601String(),
        'lastUpdatedAt': DateTime(2026, 12, 11, 9, 0).toIso8601String(),
      });
      var row = await (db.select(db.consumedFoodHistory)..where((t) => t.uuid.equals('lww-con-1'))).getSingle();
      expect(row.name, 'Oats');
      expect(row.cloudSyncStatus, 1);

      // Newer remote edit wins LWW and clears dirty flag
      await dao.upsertConsumedFoodFromCloud({
        'id': 'lww-con-1',
        'name': 'Oats Remote Winner',
        'quantity': 2.0,
        'calories': 300.0,
        'consumedAt': day.toIso8601String(),
        'lastUpdatedAt': DateTime(2026, 12, 11, 11, 0).toIso8601String(),
      });
      row = await (db.select(db.consumedFoodHistory)..where((t) => t.uuid.equals('lww-con-1'))).getSingle();
      expect(row.name, 'Oats Remote Winner');
      expect(row.quantity, 2.0);
      expect(row.cloudSyncStatus, 0);
    });

    test('depository food dirty local row obeys LWW including remote tombstone', () async {
      final dao = db.depositoryFoodsDao;
      final localTime = DateTime(2026, 12, 11, 10, 0);

      await db.into(db.depositoryFoods).insert(
            DepositoryFoodsCompanion.insert(
              uuid: const Value('lww-dep-1'),
              name: 'Banana Local',
              calories: const Value(90.0),
              updatedAt: Value(localTime),
              cloudSyncStatus: const Value(1),
            ),
          );

      // Older remote tombstone loses to newer dirty local edit
      await dao.upsertFoodFromCloud({
        'id': 'lww-dep-1',
        'isHardDeleted': true,
        'lastUpdatedAt': DateTime(2026, 12, 11, 9, 0).toIso8601String(),
      });
      var row = await (db.select(db.depositoryFoods)..where((t) => t.uuid.equals('lww-dep-1'))).getSingleOrNull();
      expect(row, isNotNull);
      expect(row!.name, 'Banana Local');
      expect(row.cloudSyncStatus, 1);

      // Newer remote edit wins LWW
      await dao.upsertFoodFromCloud({
        'id': 'lww-dep-1',
        'name': 'Banana Remote',
        'foodStats': {'calories': 105.0},
        'lastUpdatedAt': DateTime(2026, 12, 11, 11, 0).toIso8601String(),
      });
      row = await (db.select(db.depositoryFoods)..where((t) => t.uuid.equals('lww-dep-1'))).getSingleOrNull();
      expect(row!.name, 'Banana Remote');
      expect(row.cloudSyncStatus, 0);

      // Re-dirty locally, then newer remote tombstone hard-deletes it
      await (db.update(db.depositoryFoods)..where((t) => t.uuid.equals('lww-dep-1'))).write(
        DepositoryFoodsCompanion(
          updatedAt: Value(DateTime(2026, 12, 11, 12, 0)),
          cloudSyncStatus: const Value(1),
        ),
      );
      await dao.upsertFoodFromCloud({
        'id': 'lww-dep-1',
        'isHardDeleted': true,
        'lastUpdatedAt': DateTime(2026, 12, 11, 13, 0).toIso8601String(),
      });
      row = await (db.select(db.depositoryFoods)..where((t) => t.uuid.equals('lww-dep-1'))).getSingleOrNull();
      expect(row, isNull);
    });

    test('calorie goal history dirty local rule obeys LWW', () async {
      final dao = db.calorieGoalHistoryDao;

      await db.into(db.calorieGoalHistory).insert(
            CalorieGoalHistoryCompanion.insert(
              effectiveDate: '2026-12-15',
              minimumGoalCalories: 1600,
              maximumGoalCalories: 2000,
              exceededCalories: 2400,
              maxCalories: 2800,
              updatedAt: Value(DateTime(2026, 12, 15, 10, 0)),
              cloudSyncStatus: const Value(1),
            ),
          );

      // Older remote rule loses
      final skipped = await dao.upsertRuleFromCloud({
        'effectiveDate': '2026-12-15',
        'minimumGoalCalories': 1400,
        'maximumGoalCalories': 1800,
        'exceededCalories': 2200,
        'maxCalories': 2600,
        'lastUpdatedAt': DateTime(2026, 12, 15, 9, 0).toIso8601String(),
      });
      expect(skipped, isFalse);

      // Newer remote rule wins and clears cloudSyncStatus
      final applied = await dao.upsertRuleFromCloud({
        'effectiveDate': '2026-12-15',
        'minimumGoalCalories': 1700,
        'maximumGoalCalories': 2100,
        'exceededCalories': 2500,
        'maxCalories': 2900,
        'lastUpdatedAt': DateTime(2026, 12, 15, 11, 0).toIso8601String(),
      });
      expect(applied, isTrue);

      final row = await (db.select(db.calorieGoalHistory)
            ..where((t) => t.effectiveDate.equals('2026-12-15')))
          .getSingle();
      expect(row.minimumGoalCalories, 1700);
      expect(row.cloudSyncStatus, 0);
    });
  });
}
