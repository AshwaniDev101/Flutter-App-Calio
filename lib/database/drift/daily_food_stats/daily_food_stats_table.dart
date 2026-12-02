import 'package:drift/drift.dart';

@TableIndex(name: 'idx_daily_food_stats_year', columns: {#dateYear})
class DailyFoodStats extends Table {
  TextColumn get dayId => text()(); // Primary Key e.g. "2-12"
  IntColumn get dateYear => integer()(); // e.g. 2026

  RealColumn get totalCalories => real().withDefault(const Constant(0.0))();

  IntColumn get version => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastUpdatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  IntColumn get cloudSyncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {dayId};
}
