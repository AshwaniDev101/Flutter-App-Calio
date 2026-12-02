import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../daily_food_stats/daily_food_stats_table.dart';
import '../local_database.dart';
import 'consumed_diet_foods_table.dart';

part 'consumed_diet_foods_dao.g.dart';

final consumedDietFoodsDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).consumedDietFoodsDao;
});

@DriftAccessor(tables: [ConsumedDietFoods, DailyFoodStats])
class ConsumedDietFoodsDao extends DatabaseAccessor<LocalDatabase> with _$ConsumedDietFoodsDaoMixin {
  ConsumedDietFoodsDao(super.db);

  Stream<List<ConsumedDietFood>> watchConsumedFoodForDay(String dayId) {
    return (select(consumedDietFoods)
          ..where((t) => t.dayId.equals(dayId) & t.deletedAt.isNull() & t.isHardDeleted.equals(false)))
        .watch();
  }

  Future<List<ConsumedDietFood>> getPendingCloudConsumedFoods() {
    return (select(consumedDietFoods)..where((t) => t.cloudSyncStatus.equals(1))).get();
  }

  Future<void> changeConsumedCount({
    required String uuid,
    required String dayId,
    required int dateYear,
    required double deltaCount,
    required double itemCalories,
  }) async {
    await transaction(() async {
      final existing = await (select(consumedDietFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();

      final currentCount = existing?.count ?? 0.0;
      final newCount = currentCount + deltaCount;

      if (newCount <= 0) {
        if (existing != null) {
          await (update(consumedDietFoods)..where((t) => t.uuid.equals(uuid))).write(
            ConsumedDietFoodsCompanion(
              deletedAt: Value(DateTime.now()),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(DateTime.now()),
            ),
          );
        }
      } else {
        await into(consumedDietFoods).insertOnConflictUpdate(
          ConsumedDietFoodsCompanion(
            uuid: Value(uuid),
            dayId: Value(dayId),
            dateYear: Value(dateYear),
            count: Value(newCount),
            calories: Value(itemCalories),
            cloudSyncStatus: const Value(1),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      await _recalculateDayStats(dayId, dateYear);
    });
  }

  Future<void> _recalculateDayStats(String dayId, int dateYear) async {
    final activeConsumed = await (select(consumedDietFoods)
          ..where((t) => t.dayId.equals(dayId) & t.deletedAt.isNull() & t.isHardDeleted.equals(false)))
        .get();

    double total = 0.0;
    for (final item in activeConsumed) {
      total += item.count * item.calories;
    }

    await into(dailyFoodStats).insertOnConflictUpdate(
      DailyFoodStatsCompanion(
        dayId: Value(dayId),
        dateYear: Value(dateYear),
        totalCalories: Value(total),
        cloudSyncStatus: const Value(1),
        lastUpdatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> markAsCloudSynced(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    await (update(consumedDietFoods)..where((t) => t.uuid.isIn(uuids)))
        .write(const ConsumedDietFoodsCompanion(cloudSyncStatus: Value(0)));
  }

  Future<void> upsertConsumedFoodFromCloud(Map<String, dynamic> data, String dayId, int dateYear) async {
    final uuid = data['id'] as String? ?? data['uuid'] as String;
    final count = (data['count'] as num?)?.toDouble() ?? 1.0;
    final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? 0.0;

    await into(consumedDietFoods).insertOnConflictUpdate(
      ConsumedDietFoodsCompanion(
        uuid: Value(uuid),
        dayId: Value(dayId),
        dateYear: Value(dateYear),
        count: Value(count),
        calories: Value(calories),
        cloudSyncStatus: const Value(0),
        updatedAt: Value(DateTime.now()),
      ),
    );

    await _recalculateDayStats(dayId, dateYear);
  }
}
