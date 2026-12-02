import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../local_database.dart';
import 'daily_food_stats_table.dart';

part 'daily_food_stats_dao.g.dart';

final dailyFoodStatsDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).dailyFoodStatsDao;
});

@DriftAccessor(tables: [DailyFoodStats])
class DailyFoodStatsDao extends DatabaseAccessor<LocalDatabase> with _$DailyFoodStatsDaoMixin {
  DailyFoodStatsDao(super.db);

  Stream<DailyFoodStat?> watchDayStats(String dayId) {
    return (select(dailyFoodStats)..where((t) => t.dayId.equals(dayId))).watchSingleOrNull();
  }

  Stream<List<DailyFoodStat>> watchYearStats(int year) {
    return (select(dailyFoodStats)
          ..where((t) => t.dateYear.equals(year) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.lastUpdatedAt, mode: OrderingMode.desc)]))
        .watch();
  }

  Future<List<DailyFoodStat>> getPendingCloudStats() {
    return (select(dailyFoodStats)..where((t) => t.cloudSyncStatus.equals(1))).get();
  }

  Future<void> markAsCloudSynced(Iterable<String> dayIds) async {
    if (dayIds.isEmpty) return;
    await (update(dailyFoodStats)..where((t) => t.dayId.isIn(dayIds)))
        .write(const DailyFoodStatsCompanion(cloudSyncStatus: Value(0)));
  }

  Future<void> deleteDayStats(String dayId) async {
    await (update(dailyFoodStats)..where((t) => t.dayId.equals(dayId))).write(
      DailyFoodStatsCompanion(
        deletedAt: Value(DateTime.now()),
        cloudSyncStatus: const Value(1),
        lastUpdatedAt: Value(DateTime.now()),
      ),
    );
  }
}
