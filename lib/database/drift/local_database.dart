import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/calorie_config.dart';
import '../../core/utils/logger.dart';
import '../shared_preference/calorie_preferences.dart';
import 'calorie_goal_history/calorie_goal_history_dao.dart';
import 'calorie_goal_history/calorie_goal_history_table.dart';
import 'consumed_food_history/consumed_food_history_dao.dart';
import 'consumed_food_history/consumed_food_history_table.dart';
import 'depository_foods/depository_foods_dao.dart';
import 'depository_foods/depository_foods_table.dart';

part 'local_database.g.dart';

final localDatabaseProvider = Provider((ref) {
  final db = LocalDatabase();
  ref.onDispose(() async {
    await db.close();
  });
  return db;
});

@DriftDatabase(
  tables: [DepositoryFoods, ConsumedFoodHistory, CalorieGoalHistory],
  daos: [DepositoryFoodsDao, ConsumedFoodHistoryDao, CalorieGoalHistoryDao],
)
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase([String dbName = 'calio_db'])
      : super(
          driftDatabase(
            name: dbName,
            native: const DriftNativeOptions(
              databaseDirectory: getApplicationSupportDirectory,
            ),
          ),
        );

  LocalDatabase.forTesting(super.executor);

  /// Bump this when changing any table schema and add an `onUpgrade` step in
  /// [migration] alongside a schema migration test in `test/database/drift/`.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedBaselineGoalRule();
        },
      );

  Future<void> _seedBaselineGoalRule() async {
    CalorieConfig initial = const CalorieConfig();
    try {
      final prefs = await SharedPreferences.getInstance();
      initial = CaloriePreferences(prefs).loadInto(initial);
    } catch (e) {
      AppLogger.t('LocalDatabase: Could not read SharedPreferences while seeding baseline goal rule: $e');
    }

    await into(calorieGoalHistory).insert(
      CalorieGoalHistoryCompanion.insert(
        effectiveDate: CalorieGoalHistoryDao.baselineEffectiveDate,
        minimumGoalCalories: initial.minimumGoalCalories,
        maximumGoalCalories: initial.maximumGoalCalories,
        exceededCalories: initial.exceededCalories,
        maxCalories: initial.maxCalories,
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  /// Returns `true` if the local database contains any user-authored food,
  /// consumption, or custom/unsynced goal rule records.
  Future<bool> hasAnyUserData() async {
    final dep = await (select(depositoryFoods)..limit(1)).get();
    if (dep.isNotEmpty) return true;

    final con = await (select(consumedFoodHistory)..limit(1)).get();
    if (con.isNotEmpty) return true;

    final customGoals = await (select(calorieGoalHistory)
          ..where(
            (t) =>
                t.effectiveDate.isNotValue(CalorieGoalHistoryDao.baselineEffectiveDate) |
                t.cloudSyncStatus.equals(1),
          )
          ..limit(1))
        .get();
    return customGoals.isNotEmpty;
  }

  /// Wipes all user-scoped tables and re-seeds the default baseline goal rule.
  Future<void> clearAllUserData() async {
    await transaction(() async {
      await delete(consumedFoodHistory).go();
      await delete(depositoryFoods).go();
      await delete(calorieGoalHistory).go();
      await _seedBaselineGoalRule();
    });
  }
}
