import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/logger.dart';
import '../../mappers/food_cloud_mapper.dart';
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
              (t.name.lower().contains(cleanQuery) |
                  t.description.lower().contains(cleanQuery)))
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
    final uuid = entry.uuid.present ? entry.uuid.value : null;
    if (uuid == null || uuid.isEmpty) {
      await into(depositoryFoods).insertOnConflictUpdate(entry);
      return;
    }

    await transaction(() async {
      final existing = await (select(depositoryFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();
      if (existing == null) {
        await into(depositoryFoods).insert(
          entry.copyWith(
            version: entry.version.present ? entry.version : const Value(0),
          ),
        );
      } else {
        await (update(depositoryFoods)..where((t) => t.uuid.equals(uuid))).write(
          entry.copyWith(
            version: Value(existing.version + 1),
          ),
        );
      }
    });
  }

  Future<void> markAsCloudSynced(
    Iterable<String> uuids, {
    Map<String, int>? expectedVersions,
  }) async {
    if (uuids.isEmpty) return;
    await transaction(() async {
      if (expectedVersions == null) {
        await (update(depositoryFoods)..where((t) => t.uuid.isIn(uuids)))
            .write(const DepositoryFoodsCompanion(cloudSyncStatus: Value(0)));
        await (delete(depositoryFoods)..where((t) => t.uuid.isIn(uuids) & t.isHardDeleted.equals(true))).go();
        return;
      }

      final rows = await (select(depositoryFoods)..where((t) => t.uuid.isIn(uuids))).get();
      final unchangedUuids = <String>[];
      for (final row in rows) {
        final pushedVersion = expectedVersions[row.uuid];
        if (pushedVersion == null || row.version == pushedVersion) {
          unchangedUuids.add(row.uuid);
        }
      }
      if (unchangedUuids.isEmpty) return;

      await (update(depositoryFoods)..where((t) => t.uuid.isIn(unchangedUuids)))
          .write(const DepositoryFoodsCompanion(cloudSyncStatus: Value(0)));
      await (delete(depositoryFoods)..where((t) => t.uuid.isIn(unchangedUuids) & t.isHardDeleted.equals(true))).go();
    });
  }

  Future<void> softDeleteDepositoryFood(String uuid) async {
    await transaction(() async {
      final existing = await (select(depositoryFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();
      if (existing == null) return;
      final now = DateTime.now();
      AppLogger.d("DepositoryFoodsDao: Soft-deleting depository food item (uuid: $uuid)");
      await (update(depositoryFoods)..where((t) => t.uuid.equals(uuid))).write(
        DepositoryFoodsCompanion(
          deletedAt: Value(now),
          isHardDeleted: const Value(false),
          version: Value(existing.version + 1),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> restoreDepositoryFood(String uuid) async {
    await transaction(() async {
      final existing = await (select(depositoryFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();
      if (existing == null) return;
      AppLogger.d("DepositoryFoodsDao: Restoring depository food item (uuid: $uuid)");
      await (update(depositoryFoods)..where((t) => t.uuid.equals(uuid))).write(
        DepositoryFoodsCompanion(
          deletedAt: const Value(null),
          isHardDeleted: const Value(false),
          version: Value(existing.version + 1),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<void> markAsPendingTombstone(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    final now = DateTime.now();
    await transaction(() async {
      final rows = await (select(depositoryFoods)..where((t) => t.uuid.isIn(uuids))).get();
      for (final row in rows) {
        await (update(depositoryFoods)..where((t) => t.uuid.equals(row.uuid))).write(
          DepositoryFoodsCompanion(
            isHardDeleted: const Value(true),
            deletedAt: Value(now),
            version: Value(row.version + 1),
            cloudSyncStatus: const Value(1),
            updatedAt: Value(now),
          ),
        );
      }
    });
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
    final parsed = FoodCloudMapper.parseDepositoryFood(
      data,
      logContext: 'DepositoryFoodsDao',
    );
    if (parsed == null) return;

    final uuid = parsed.uuid;
    final existing = await (select(depositoryFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();

    final remoteUpdatedAt = parsed.updatedAt;
    if (existing != null) {
      if (existing.cloudSyncStatus == 1) {
        if (remoteUpdatedAt == null || !remoteUpdatedAt.isAfter(existing.updatedAt)) {
          AppLogger.d(
            "DepositoryFoodsDao: Kept local pending edit for uuid '$uuid' (local: ${existing.updatedAt} >= remote: $remoteUpdatedAt)",
          );
          return;
        }
        AppLogger.d(
          "DepositoryFoodsDao: Remote wins LWW over local pending edit for uuid '$uuid' (remote: $remoteUpdatedAt > local: ${existing.updatedAt})",
        );
      } else if (remoteUpdatedAt != null && remoteUpdatedAt.isBefore(existing.updatedAt)) {
        AppLogger.d(
          "DepositoryFoodsDao: Skipped stale remote cloud pull for uuid '$uuid' (remoteUpdatedAt: $remoteUpdatedAt < local: ${existing.updatedAt})",
        );
        return;
      }
    }

    // Catalog items are hard-deleted locally on remote tombstones because past
    // consumed_food_history entries already store immutable food snapshots.
    if (parsed.isHardDeleted) {
      AppLogger.d("DepositoryFoodsDao: Hard-deleting uuid '$uuid' from local DB via cloud tombstone");
      await (delete(depositoryFoods)..where((t) => t.uuid.equals(uuid))).go();
      return;
    }

    // Skip redundant database writes if local record is already identical
    if (existing != null &&
        existing.cloudSyncStatus == 0 &&
        existing.name == parsed.name &&
        existing.description == parsed.description &&
        existing.calories == parsed.calories &&
        existing.measurementValue == parsed.measurementValue &&
        existing.measurementType == parsed.measurementType &&
        existing.price == parsed.price &&
        existing.currency == parsed.currency &&
        existing.deletedAt == parsed.deletedAt &&
        (parsed.version == null || existing.version == parsed.version)) {
      return;
    }

    AppLogger.d("DepositoryFoodsDao: Upserting depository food '${parsed.name}' from cloud (uuid: $uuid, deletedAt: ${parsed.deletedAt})");

    final companion = DepositoryFoodsCompanion(
      uuid: Value(uuid),
      name: Value(parsed.name),
      description: Value(parsed.description),
      calories: Value(parsed.calories),
      measurementValue: Value(parsed.measurementValue),
      measurementType: Value(parsed.measurementType),
      price: Value(parsed.price),
      currency: Value(parsed.currency),
      version: parsed.version != null ? Value(parsed.version!) : const Value.absent(),
      deletedAt: Value(parsed.deletedAt),
      isHardDeleted: const Value(false),
      cloudSyncStatus: const Value(0),
      updatedAt: Value(remoteUpdatedAt ?? DateTime.now()),
    );

    if (existing == null) {
      await into(depositoryFoods).insert(companion);
    } else {
      await (update(depositoryFoods)..where((t) => t.uuid.equals(uuid))).write(companion);
    }
  }
}
