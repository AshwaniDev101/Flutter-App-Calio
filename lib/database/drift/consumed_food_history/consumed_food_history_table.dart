import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

// --- PERFORMANCE INDEXES ---
// Creates hidden lookup tables sorted by specific columns.
// Indexes our heaviest queries: filtering daily logs by date (consumed_at),
// looking up entries by catalog ID (depository_food_id), filtering active records (deleted_at, is_hard_deleted),
// and finding pending unsynced records for cloud push (cloud_sync_status).
@DataClassName('ConsumedFoodHistoryEntry')
@TableIndex(name: 'idx_consumed_food_history_consumed_at', columns: {#consumedAt})
@TableIndex(name: 'idx_consumed_food_history_depository_food_id', columns: {#depositoryFoodId})
@TableIndex(name: 'idx_consumed_food_history_updated_at', columns: {#updatedAt})
@TableIndex(name: 'idx_consumed_food_history_active', columns: {#deletedAt, #isHardDeleted})
@TableIndex(name: 'idx_consumed_food_history_sync', columns: {#cloudSyncStatus})
class ConsumedFoodHistory extends Table {
  TextColumn get uuid => text().clientDefault(() => const Uuid().v4())();
  TextColumn get depositoryFoodId => text().nullable()();

  TextColumn get name => text().withLength(min: 1, max: 255)();
  TextColumn get description => text().withDefault(const Constant(''))();
  RealColumn get calories => real().withDefault(const Constant(0.0))();
  RealColumn get measurementValue => real().withDefault(const Constant(0.0))();
  TextColumn get measurementType => text().withDefault(const Constant('g'))();
  RealColumn get price => real().withDefault(const Constant(0.0))();
  TextColumn get currency => text().withDefault(const Constant('₹'))();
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
