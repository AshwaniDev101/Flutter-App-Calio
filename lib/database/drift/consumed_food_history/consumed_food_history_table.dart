import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

@DataClassName('ConsumedFoodHistoryEntry')
@TableIndex(name: 'idx_consumed_food_history_consumed_at', columns: {#consumedAt})
@TableIndex(name: 'idx_consumed_food_history_updated_at', columns: {#updatedAt})
@TableIndex(name: 'idx_consumed_food_history_active', columns: {#deletedAt, #isHardDeleted})
class ConsumedFoodHistory extends Table {
  TextColumn get uuid => text().clientDefault(() => const Uuid().v4())();
  TextColumn get globalFoodId => text().nullable()();

  TextColumn get name => text().withLength(min: 1, max: 255)();
  RealColumn get calories => real().withDefault(const Constant(0.0))();
  RealColumn get weight => real().withDefault(const Constant(0.0))();
  RealColumn get quantity => real().withDefault(const Constant(1.0))();

  DateTimeColumn get consumedAt => dateTime().withDefault(currentDateAndTime)();

  IntColumn get version => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get isHardDeleted => boolean().withDefault(const Constant(false))();

  IntColumn get cloudSyncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {uuid};
}
