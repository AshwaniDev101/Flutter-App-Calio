import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/helpers/timestamp_helper.dart';
import '../../../core/utils/logger.dart';
import '../local_database.dart';
import 'global_foods_table.dart';

part 'global_foods_dao.g.dart';

final globalFoodsDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).globalFoodsDao;
});

@DriftAccessor(tables: [GlobalFoods])
class GlobalFoodsDao extends DatabaseAccessor<LocalDatabase> with _$GlobalFoodsDaoMixin {
  GlobalFoodsDao(super.db);

  Stream<List<GlobalFood>> watchGlobalFoods() {
    return (select(globalFoods)
          ..where((t) => t.deletedAt.isNull() & t.isHardDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .watch();
  }

  Future<List<GlobalFood>> searchGlobalFoods(String query) {
    final cleanQuery = query.trim().toLowerCase();
    return (select(globalFoods)
          ..where((t) =>
              t.deletedAt.isNull() &
              t.isHardDeleted.equals(false) &
              t.name.lower().contains(cleanQuery))
          ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .get();
  }

  Stream<List<GlobalFood>> watchTrashGlobalFoods() {
    return (select(globalFoods)
          ..where((t) => t.deletedAt.isNotNull() & t.isHardDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.deletedAt, mode: OrderingMode.desc)]))
        .watch();
  }

  Future<List<GlobalFood>> getPendingCloudFoods() {
    return (select(globalFoods)..where((t) => t.cloudSyncStatus.equals(1))).get();
  }

  Future<List<GlobalFood>> getAllGlobalFoods() {
    return select(globalFoods).get();
  }

  Future<void> importGlobalFoods(List<GlobalFood> foods) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(globalFoods, foods);
    });
  }

  Future<void> insertOrUpdateGlobalFood(GlobalFoodsCompanion entry) async {
    await into(globalFoods).insertOnConflictUpdate(entry);
  }

  Future<void> markAsCloudSynced(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    await transaction(() async {
      await (update(globalFoods)..where((t) => t.uuid.isIn(uuids)))
          .write(const GlobalFoodsCompanion(cloudSyncStatus: Value(0)));
      await (delete(globalFoods)..where((t) => t.uuid.isIn(uuids) & t.isHardDeleted.equals(true))).go();
    });
  }

  Future<void> softDeleteGlobalFood(String uuid) async {
    AppLogger.d("GlobalFoodsDao: Soft-deleting global food item (uuid: $uuid)");
    await (update(globalFoods)..where((t) => t.uuid.equals(uuid))).write(
      GlobalFoodsCompanion(
        deletedAt: Value(DateTime.now()),
        isHardDeleted: const Value(false),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> restoreGlobalFood(String uuid) async {
    AppLogger.d("GlobalFoodsDao: Restoring global food item (uuid: $uuid)");
    await (update(globalFoods)..where((t) => t.uuid.equals(uuid))).write(
      GlobalFoodsCompanion(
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
    await (update(globalFoods)..where((t) => t.uuid.isIn(uuids))).write(
      GlobalFoodsCompanion(
        isHardDeleted: const Value(true),
        deletedAt: Value(now),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(now),
      ),
    );
  }

  Future<List<String>> emptyLocalTrash() async {
    final trashed = await (select(globalFoods)..where((t) => t.deletedAt.isNotNull() & t.isHardDeleted.equals(false))).get();
    final uuids = trashed.map((f) => f.uuid).toList();
    if (uuids.isNotEmpty) {
      await markAsPendingTombstone(uuids);
    }
    return uuids;
  }

  Future<void> upsertFoodFromCloud(Map<String, dynamic> data) async {
    final uuid = data['id'] as String? ?? data['uuid'] as String?;
    if (uuid == null) return;

    final existing = await (select(globalFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();

    // Protect local pending changes (cloudSyncStatus == 1) from stale remote cloud overwrites
    if (existing != null && existing.cloudSyncStatus == 1) {
      AppLogger.d("GlobalFoodsDao: Skipped remote cloud pull for uuid '$uuid' - local record has pending unsynced changes");
      return;
    }

    final isHardDeleted = data['isHardDeleted'] as bool? ?? false;

    if (isHardDeleted) {
      AppLogger.d("GlobalFoodsDao: Hard-deleting uuid '$uuid' from local DB via cloud tombstone");
      await (delete(globalFoods)..where((t) => t.uuid.equals(uuid))).go();
      return;
    }

    final name = data['name'] as String? ?? '';
    final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0;
    final weight = (data['foodStats']?['weight'] as num?)?.toDouble() ?? (data['weight'] as num?)?.toDouble() ?? 0.0;
    final DateTime? deletedAt = TimestampHelper.parseToDateTime(data['deletedAt']);

    // Skip redundant database writes if local record is already identical
    if (existing != null &&
        existing.cloudSyncStatus == 0 &&
        existing.name == name &&
        existing.calories == calories &&
        existing.weight == weight &&
        existing.deletedAt == deletedAt) {
      return;
    }

    AppLogger.d("GlobalFoodsDao: Upserting global food '$name' from cloud (uuid: $uuid, deletedAt: $deletedAt)");

    final companion = GlobalFoodsCompanion(
      uuid: Value(uuid),
      name: Value(name),
      calories: Value(calories),
      weight: Value(weight),
      deletedAt: Value(deletedAt),
      isHardDeleted: const Value(false),
      cloudSyncStatus: const Value(0),
      updatedAt: Value(DateTime.now()),
    );

    if (existing == null) {
      await into(globalFoods).insert(companion);
    } else {
      await (update(globalFoods)..where((t) => t.uuid.equals(uuid))).write(companion);
    }
  }
}
