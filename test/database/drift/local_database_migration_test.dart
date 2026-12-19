import 'package:calio/database/drift/calorie_goal_history/calorie_goal_history_dao.dart';
import 'package:calio/database/drift/local_database.dart';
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

  group('LocalDatabase creation & sync conflict rules', () {
    test('seeds baseline calorie goal rule on fresh creation', () async {
      final rules = await db.calorieGoalHistoryDao.getAllRules();
      expect(rules, isNotEmpty);
      expect(
        rules.any((r) => r.effectiveDate == CalorieGoalHistoryDao.baselineEffectiveDate),
        isTrue,
      );
    });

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
  });
}
