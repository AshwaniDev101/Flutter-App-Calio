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
    final uuid = data['id'] as String? ?? data['uuid'] as String?;
    if (uuid == null) return;

    final existing = await (select(depositoryFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();

    // Protect local pending changes (cloudSyncStatus == 1) from stale remote cloud overwrites
    if (existing != null && existing.cloudSyncStatus == 1) {
      AppLogger.d("DepositoryFoodsDao: Skipped remote cloud pull for uuid '$uuid' - local record has pending unsynced changes");
      return;
    }

    final DateTime? remoteUpdatedAt =
        TimestampHelper.parseToDateTime(data['updatedAt'] ?? data['lastUpdatedAt']);

    if (existing != null &&
        remoteUpdatedAt != null &&
        remoteUpdatedAt.isBefore(existing.updatedAt)) {
      AppLogger.d("DepositoryFoodsDao: Skipped stale remote cloud pull for uuid '$uuid' (remoteUpdatedAt: $remoteUpdatedAt < local: ${existing.updatedAt})");
      return;
    }

    final isHardDeleted = data['isHardDeleted'] as bool? ?? false;

    if (isHardDeleted) {
      AppLogger.d("DepositoryFoodsDao: Hard-deleting uuid '$uuid' from local DB via cloud tombstone");
      await (delete(depositoryFoods)..where((t) => t.uuid.equals(uuid))).go();
      return;
    }

    final foodStats = data['foodStats'] is Map ? data['foodStats'] as Map : null;
    final rawName = (data['name'] as String? ?? '').trim();
    if (rawName.isEmpty) {
      AppLogger.w("DepositoryFoodsDao: Skipping remote depository food with empty name (uuid: $uuid)");
      return;
    }
    final name = rawName.length > 255 ? rawName.substring(0, 255) : rawName;
    if (rawName.length > 255) {
      AppLogger.w("DepositoryFoodsDao: Truncated remote depository food name exceeding 255 chars (uuid: $uuid)");
    }

    final description = (data['description'] as String?) ??
        (foodStats?['description'] as String?) ??
        '';
    final calories = (foodStats?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0;
    final measurementValue = (foodStats?['measurementValue'] as num?)?.toDouble() ??
        (foodStats?['weight'] as num?)?.toDouble() ??
        (data['measurementValue'] as num?)?.toDouble() ??
        (data['weight'] as num?)?.toDouble() ??
        0.0;
    final measurementType = (foodStats?['measurementType'] as String?) ??
        (data['measurementType'] as String?) ??
        'g';
    final price = (foodStats?['price'] as num?)?.toDouble() ??
        (data['price'] as num?)?.toDouble() ??
        0.0;
    final currency = (foodStats?['currency'] as String?) ??
        (data['currency'] as String?) ??
        '₹';
    final DateTime? deletedAt = TimestampHelper.parseToDateTime(data['deletedAt']);

    // Skip redundant database writes if local record is already identical
    if (existing != null &&
        existing.cloudSyncStatus == 0 &&
        existing.name == name &&
        existing.description == description &&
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
      description: Value(description),
      calories: Value(calories),
      measurementValue: Value(measurementValue),
      measurementType: Value(measurementType),
      price: Value(price),
      currency: Value(currency),
      deletedAt: Value(deletedAt),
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
