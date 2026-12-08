import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../local_database.dart';
import 'calorie_goal_history_table.dart';

part 'calorie_goal_history_dao.g.dart';

final calorieGoalHistoryDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).calorieGoalHistoryDao;
});

@DriftAccessor(tables: [CalorieGoalHistory])
class CalorieGoalHistoryDao extends DatabaseAccessor<LocalDatabase>
    with _$CalorieGoalHistoryDaoMixin {
  CalorieGoalHistoryDao(super.db);

  static const String baselineEffectiveDate = '1970-01-01';

  Stream<List<CalorieGoalHistoryEntry>> watchAllRules() {
    return (select(calorieGoalHistory)
          ..orderBy([(t) => OrderingTerm.asc(t.effectiveDate)]))
        .watch();
  }

  Future<List<CalorieGoalHistoryEntry>> getAllRules() {
    return (select(calorieGoalHistory)
          ..orderBy([(t) => OrderingTerm.asc(t.effectiveDate)]))
        .get();
  }

  Future<void> upsertRule({
    required String effectiveDate,
    required CalorieConfig config,
  }) async {
    await into(calorieGoalHistory).insertOnConflictUpdate(
      CalorieGoalHistoryCompanion.insert(
        effectiveDate: effectiveDate,
        minimumGoalCalories: config.minimumGoalCalories,
        maximumGoalCalories: config.maximumGoalCalories,
        exceededCalories: config.exceededCalories,
        maxCalories: config.maxCalories,
        updatedAt: Value(DateTime.now()),
        cloudSyncStatus: const Value(1),
      ),
    );
  }

  Future<void> replaceAllWithRule(CalorieConfig config) async {
    await transaction(() async {
      await delete(calorieGoalHistory).go();
      await into(calorieGoalHistory).insert(
        CalorieGoalHistoryCompanion.insert(
          effectiveDate: baselineEffectiveDate,
          minimumGoalCalories: config.minimumGoalCalories,
          maximumGoalCalories: config.maximumGoalCalories,
          exceededCalories: config.exceededCalories,
          maxCalories: config.maxCalories,
          updatedAt: Value(DateTime.now()),
          cloudSyncStatus: const Value(1),
        ),
      );
    });
  }

  Future<void> importRules(List<CalorieGoalHistoryEntry> entries) async {
    if (entries.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(calorieGoalHistory, entries);
    });
  }
}
