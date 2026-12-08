import 'package:drift/drift.dart';

@DataClassName('CalorieGoalHistoryEntry')
class CalorieGoalHistory extends Table {
  /// ISO date key ('YYYY-MM-DD') from which this rule takes effect.
  TextColumn get effectiveDate => text()();

  RealColumn get minimumGoalCalories => real()();
  RealColumn get maximumGoalCalories => real()();
  RealColumn get exceededCalories => real()();
  RealColumn get maxCalories => real()();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get cloudSyncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {effectiveDate};
}
