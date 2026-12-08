import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/calorie_config.dart';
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

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedBaselineGoalRule();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(calorieGoalHistory);
            await _seedBaselineGoalRule();
          }
        },
      );

  Future<void> _seedBaselineGoalRule() async {
    CalorieConfig initial = const CalorieConfig();
    try {
      final prefs = await SharedPreferences.getInstance();
      initial = CaloriePreferences(prefs).loadInto(initial);
    } catch (_) {}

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
}
