import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

// --- PERFORMANCE INDEXES ---
// Creates hidden lookup tables sorted by specific columns.
// This ensures that when we load catalog items, search by name, or check active status,
// SQLite jumps the cursor straight to matching records instantly without full table scans.
@TableIndex(name: 'idx_depository_foods_updated_at', columns: {#updatedAt})
@TableIndex(name: 'idx_depository_foods_active', columns: {#deletedAt, #isHardDeleted})
@TableIndex(name: 'idx_depository_foods_name', columns: {#name})
@TableIndex(name: 'idx_depository_foods_sync', columns: {#cloudSyncStatus})
class DepositoryFoods extends Table {
  TextColumn get uuid => text().clientDefault(() => const Uuid().v4())();
  TextColumn get name => text().withLength(min: 1, max: 255)();
  TextColumn get description => text().withDefault(const Constant(''))();
  RealColumn get calories => real().withDefault(const Constant(0.0))();
  RealColumn get measurementValue => real().withDefault(const Constant(0.0))();
  TextColumn get measurementType => text().withDefault(const Constant('g'))();
  RealColumn get price => real().withDefault(const Constant(0.0))();
  TextColumn get currency => text().withDefault(const Constant('₹'))();

  IntColumn get version => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get isHardDeleted => boolean().withDefault(const Constant(false))();

  IntColumn get cloudSyncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {uuid};
}
