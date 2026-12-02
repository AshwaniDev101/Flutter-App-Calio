import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../local_database.dart';
import 'daily_food_stats_table.dart';

part 'daily_food_stats_dao.g.dart';

final dailyFoodStatsDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).dailyFoodStatsDao;
});

@DriftAccessor(tables: [DailyFoodStats])
class DailyFoodStatsDao extends DatabaseAccessor<LocalDatabase> with _$DailyFoodStatsDaoMixin {
  DailyFoodStatsDao(super.db);

  Stream<DailyFoodStat?> watchDayStats(DateTime date) {
    final dateKey = DateTimeHelper.toIsoDateString(date);
    return (select(dailyFoodStats)..where((t) => t.date.equals(dateKey))).watchSingleOrNull();
  }

  Stream<List<DailyFoodStat>> watchYearStats(int year) {
    final yearPrefix = '$year-';
    return (select(dailyFoodStats)
          ..where((t) => t.date.like('$yearPrefix%') & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.lastUpdatedAt, mode: OrderingMode.desc)]))
        .watch();
  }

  Stream<List<DailyFoodStat>> watchAllStats() {
    return (select(dailyFoodStats)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.date, mode: OrderingMode.asc)]))
        .watch();
  }

  Future<List<DailyFoodStat>> getPendingCloudStats() {
    return (select(dailyFoodStats)..where((t) => t.cloudSyncStatus.equals(1))).get();
  }

  Future<void> markAsCloudSynced(Iterable<String> dates) async {
    if (dates.isEmpty) return;
    await (update(dailyFoodStats)..where((t) => t.date.isIn(dates)))
        .write(const DailyFoodStatsCompanion(cloudSyncStatus: Value(0)));
  }

  Future<void> deleteDayStats(DateTime date) async {
    final dateKey = DateTimeHelper.toIsoDateString(date);
    await (update(dailyFoodStats)..where((t) => t.date.equals(dateKey))).write(
      DailyFoodStatsCompanion(
        deletedAt: Value(DateTime.now()),
        cloudSyncStatus: const Value(1),
        lastUpdatedAt: Value(DateTime.now()),
      ),
    );
  }
}
