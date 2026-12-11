import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/helpers/timestamp_helper.dart';
import '../../../core/utils/logger.dart';
import '../local_database.dart';
import 'depository_foods_table.dart';

part 'depository_foods_dao.g.dart';

final depositoryFoodsDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).depositoryFoodsDao;
});

@DriftAccessor(tables: [DepositoryFoods])
class DepositoryFoodsDao extends DatabaseAccessor<LocalDatabase> with _$DepositoryFoodsDaoMixin {
  DepositoryFoodsDao(super.db);

  Stream<List<DepositoryFood>> watchDepositoryFoods() {
    return (select(depositoryFoods)
          ..where((t) => t.deletedAt.isNull() & t.isHardDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .watch();
  }

  Future<List<DepositoryFood>> searchDepositoryFoods(String query) {
    final cleanQuery = query.trim().toLowerCase();
    return (select(depositoryFoods)
          ..where((t) =>
              t.deletedAt.isNull() &
              t.isHardDeleted.equals(false) &
              t.name.lower().contains(cleanQuery))
          ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .get();
  }

  Stream<List<DepositoryFood>> watchTrashDepositoryFoods() {
    return (select(depositoryFoods)
          ..where((t) => t.deletedAt.isNotNull() & t.isHardDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.deletedAt, mode: OrderingMode.desc)]))
        .watch();
  }

  Future<List<DepositoryFood>> getPendingCloudFoods() {
    return (select(depositoryFoods)..where((t) => t.cloudSyncStatus.equals(1))).get();
  }

  Future<List<DepositoryFood>> getAllDepositoryFoods() {
    return select(depositoryFoods).get();
  }

  Future<void> importDepositoryFoods(List<DepositoryFood> foods) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(depositoryFoods, foods);
    });
  }

  Future<void> insertOrUpdateDepositoryFood(DepositoryFoodsCompanion entry) async {
    await into(depositoryFoods).insertOnConflictUpdate(entry);
  }

  Future<void> markAsCloudSynced(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    await transaction(() async {
      await (update(depositoryFoods)..where((t) => t.uuid.isIn(uuids)))
          .write(const DepositoryFoodsCompanion(cloudSyncStatus: Value(0)));
      await (delete(depositoryFoods)..where((t) => t.uuid.isIn(uuids) & t.isHardDeleted.equals(true))).go();
    });
  }

  Future<void> softDeleteDepositoryFood(String uuid) async {
    AppLogger.d("DepositoryFoodsDao: Soft-deleting depository food item (uuid: $uuid)");
    await (update(depositoryFoods)..where((t) => t.uuid.equals(uuid))).write(
      DepositoryFoodsCompanion(
        deletedAt: Value(DateTime.now()),
        isHardDeleted: const Value(false),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> restoreDepositoryFood(String uuid) async {
    AppLogger.d("DepositoryFoodsDao: Restoring depository food item (uuid: $uuid)");
    await (update(depositoryFoods)..where((t) => t.uuid.equals(uuid))).write(
      DepositoryFoodsCompanion(
        deletedAt: const Value(null),
        isHardDeleted: const Value(false),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> markAsPendingTombstone(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    final now = DateTime.now();
    await (update(depositoryFoods)..where((t) => t.uuid.isIn(uuids))).write(
      DepositoryFoodsCompanion(
        isHardDeleted: const Value(true),
        deletedAt: Value(now),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(now),
      ),
    );
  }

  Future<List<String>> emptyLocalTrash() async {
    final trashed = await (select(depositoryFoods)..where((t) => t.deletedAt.isNotNull() & t.isHardDeleted.equals(false))).get();
    final uuids = trashed.map((f) => f.uuid).toList();
    if (uuids.isNotEmpty) {
      await markAsPendingTombstone(uuids);
    }
    return uuids;
  }

  Future<void> upsertFoodFromCloud(Map<String, dynamic> data) async {
    final uuid = data['id'] as String? ?? data['uuid'] as String?;
    if (uuid == null) return;

    final existing = await (select(depositoryFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();

    // Protect local pending changes (cloudSyncStatus == 1) from stale remote cloud overwrites
    if (existing != null && existing.cloudSyncStatus == 1) {
      AppLogger.d("DepositoryFoodsDao: Skipped remote cloud pull for uuid '$uuid' - local record has pending unsynced changes");
      return;
    }

    final isHardDeleted = data['isHardDeleted'] as bool? ?? false;

    if (isHardDeleted) {
      AppLogger.d("DepositoryFoodsDao: Hard-deleting uuid '$uuid' from local DB via cloud tombstone");
      await (delete(depositoryFoods)..where((t) => t.uuid.equals(uuid))).go();
      return;
    }

    final name = data['name'] as String? ?? '';
    final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0;
    final measurementValue = (data['foodStats']?['measurementValue'] as num?)?.toDouble() ??
        (data['foodStats']?['weight'] as num?)?.toDouble() ??
        (data['measurementValue'] as num?)?.toDouble() ??
        (data['weight'] as num?)?.toDouble() ??
        0.0;
    final measurementType = (data['foodStats']?['measurementType'] as String?) ??
        (data['measurementType'] as String?) ??
        'g';
    final price = (data['foodStats']?['price'] as num?)?.toDouble() ??
        (data['price'] as num?)?.toDouble() ??
        0.0;
    final currency = (data['foodStats']?['currency'] as String?) ??
        (data['currency'] as String?) ??
        '₹';
    final DateTime? deletedAt = TimestampHelper.parseToDateTime(data['deletedAt']);

    // Skip redundant database writes if local record is already identical
    if (existing != null &&
        existing.cloudSyncStatus == 0 &&
        existing.name == name &&
        existing.calories == calories &&
        existing.measurementValue == measurementValue &&
        existing.measurementType == measurementType &&
        existing.price == price &&
        existing.currency == currency &&
        existing.deletedAt == deletedAt) {
      return;
    }

    AppLogger.d("DepositoryFoodsDao: Upserting depository food '$name' from cloud (uuid: $uuid, deletedAt: $deletedAt)");

    final companion = DepositoryFoodsCompanion(
      uuid: Value(uuid),
      name: Value(name),
      calories: Value(calories),
      measurementValue: Value(measurementValue),
      measurementType: Value(measurementType),
      price: Value(price),
      currency: Value(currency),
      deletedAt: Value(deletedAt),
      isHardDeleted: const Value(false),
      cloudSyncStatus: const Value(0),
      updatedAt: Value(DateTime.now()),
    );

    if (existing == null) {
      await into(depositoryFoods).insert(companion);
    } else {
      await (update(depositoryFoods)..where((t) => t.uuid.equals(uuid))).write(companion);
    }
  }
}
