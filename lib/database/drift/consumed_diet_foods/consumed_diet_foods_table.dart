import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

@DataClassName('ConsumedDietFood')
@TableIndex(name: 'idx_consumed_diet_foods_day_id', columns: {#dayId})
@TableIndex(name: 'idx_consumed_diet_foods_updated_at', columns: {#updatedAt})
@TableIndex(name: 'idx_consumed_diet_foods_active', columns: {#deletedAt, #isHardDeleted})
class ConsumedDietFoods extends Table {
  TextColumn get uuid => text().clientDefault(() => const Uuid().v4())();
  TextColumn get dayId => text()();
  IntColumn get dateYear => integer()();

  RealColumn get count => real().withDefault(const Constant(1.0))();
  RealColumn get calories => real().withDefault(const Constant(0.0))();

  IntColumn get version => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get isHardDeleted => boolean().withDefault(const Constant(false))();

  IntColumn get cloudSyncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {uuid};
}
