import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/timestamp_helper.dart';
import '../../../core/utils/logger.dart';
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

  Future<List<CalorieGoalHistoryEntry>> getPendingCloudRules() {
    return (select(calorieGoalHistory)
          ..where((t) => t.cloudSyncStatus.equals(1)))
        .get();
  }

  Future<void> markAsCloudSynced(Iterable<String> effectiveDates) async {
    if (effectiveDates.isEmpty) return;
    await (update(calorieGoalHistory)
          ..where((t) => t.effectiveDate.isIn(effectiveDates)))
        .write(const CalorieGoalHistoryCompanion(cloudSyncStatus: Value(0)));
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

  Future<bool> upsertRuleFromCloud(Map<String, dynamic> data) async {
    final effectiveDate =
        (data['effectiveDate'] as String? ?? data['id'] as String?)?.trim();
    if (effectiveDate == null || effectiveDate.isEmpty) return false;

    final existing = await (select(calorieGoalHistory)
          ..where((t) => t.effectiveDate.equals(effectiveDate)))
        .getSingleOrNull();

    final remoteUpdatedAt = TimestampHelper.parseToDateTime(
      data['lastUpdatedAt'] ?? data['updatedAt'],
    );
    if (existing != null) {
      if (existing.cloudSyncStatus == 1) {
        if (remoteUpdatedAt == null || !remoteUpdatedAt.isAfter(existing.updatedAt)) {
          AppLogger.d(
            "CalorieGoalHistoryDao: Kept local pending rule '$effectiveDate' (local: ${existing.updatedAt} >= remote: $remoteUpdatedAt)",
          );
          return false;
        }
        AppLogger.d(
          "CalorieGoalHistoryDao: Remote wins LWW over local pending rule '$effectiveDate' (remote: $remoteUpdatedAt > local: ${existing.updatedAt})",
        );
      } else if (remoteUpdatedAt != null && remoteUpdatedAt.isBefore(existing.updatedAt)) {
        AppLogger.d(
          "CalorieGoalHistoryDao: Skipped stale remote rule '$effectiveDate' (remote: $remoteUpdatedAt < local: ${existing.updatedAt})",
        );
        return false;
      }
    }

    final isDeleted =
        data['_isDeleted'] == true || data['isHardDeleted'] == true;
    if (isDeleted) {
      if (effectiveDate == baselineEffectiveDate || existing == null) {
        return false;
      }
      AppLogger.d(
        "CalorieGoalHistoryDao: Removing rule '$effectiveDate' due to remote deletion",
      );
      final deleted = await (delete(calorieGoalHistory)
            ..where((t) => t.effectiveDate.equals(effectiveDate)))
          .go();
      return deleted > 0;
    }

    final minGoal = (data['minimumGoalCalories'] as num?)?.toDouble();
    final maxGoal = (data['maximumGoalCalories'] as num?)?.toDouble();
    final exceeded = (data['exceededCalories'] as num?)?.toDouble();
    final maxCal = (data['maxCalories'] as num?)?.toDouble();

    if (minGoal == null ||
        maxGoal == null ||
        exceeded == null ||
        maxCal == null) {
      return false;
    }
    if (minGoal <= 0 ||
        minGoal >= maxGoal ||
        maxGoal >= exceeded ||
        exceeded >= maxCal) {
      AppLogger.w(
        "CalorieGoalHistoryDao: Ignored invalid remote rule for '$effectiveDate' ($minGoal, $maxGoal, $exceeded, $maxCal)",
      );
      return false;
    }

    if (existing != null &&
        existing.cloudSyncStatus == 0 &&
        existing.minimumGoalCalories == minGoal &&
        existing.maximumGoalCalories == maxGoal &&
        existing.exceededCalories == exceeded &&
        existing.maxCalories == maxCal) {
      return false;
    }

    final updatedAt = remoteUpdatedAt ?? DateTime.now();

    AppLogger.d(
      "CalorieGoalHistoryDao: Upserting calorie goal rule '$effectiveDate' from cloud ($minGoal/$maxGoal/$exceeded/$maxCal)",
    );

    await into(calorieGoalHistory).insertOnConflictUpdate(
      CalorieGoalHistoryCompanion(
        effectiveDate: Value(effectiveDate),
        minimumGoalCalories: Value(minGoal),
        maximumGoalCalories: Value(maxGoal),
        exceededCalories: Value(exceeded),
        maxCalories: Value(maxCal),
        updatedAt: Value(updatedAt),
        cloudSyncStatus: const Value(0),
      ),
    );
    return true;
  }

  Future<bool> pruneSyncedRulesNotIn(Set<String> remoteDates) async {
    if (remoteDates.isEmpty) return false;
    final deletedCount = await (delete(calorieGoalHistory)
          ..where(
            (t) =>
                t.cloudSyncStatus.equals(0) &
                t.effectiveDate.isNotValue(baselineEffectiveDate) &
                t.effectiveDate.isNotIn(remoteDates),
          ))
        .go();
    if (deletedCount > 0) {
      AppLogger.d(
        "CalorieGoalHistoryDao: Pruned $deletedCount local goal rule(s) no longer present in cloud",
      );
    }
    return deletedCount > 0;
  }
}
