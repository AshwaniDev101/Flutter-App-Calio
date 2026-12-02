import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../local_database.dart';
import 'global_diet_foods_table.dart';

part 'global_diet_foods_dao.g.dart';

final globalDietFoodsDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).globalDietFoodsDao;
});

@DriftAccessor(tables: [GlobalDietFoods])
class GlobalDietFoodsDao extends DatabaseAccessor<LocalDatabase> with _$GlobalDietFoodsDaoMixin {
  GlobalDietFoodsDao(super.db);

  Stream<List<GlobalDietFood>> watchGlobalFoods() {
    return (select(globalDietFoods)
          ..where((t) => t.deletedAt.isNull() & t.isHardDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .watch();
  }

  Future<List<GlobalDietFood>> getPendingCloudFoods() {
    return (select(globalDietFoods)..where((t) => t.cloudSyncStatus.equals(1))).get();
  }

  Future<void> insertOrUpdateGlobalFood(GlobalDietFoodsCompanion entry) async {
    await into(globalDietFoods).insertOnConflictUpdate(entry);
  }

  Future<void> markAsCloudSynced(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    await (update(globalDietFoods)..where((t) => t.uuid.isIn(uuids)))
        .write(const GlobalDietFoodsCompanion(cloudSyncStatus: Value(0)));
  }

  Future<void> softDeleteGlobalFood(String uuid) async {
    await (update(globalDietFoods)..where((t) => t.uuid.equals(uuid))).write(
      GlobalDietFoodsCompanion(
        deletedAt: Value(DateTime.now()),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> upsertFoodFromCloud(Map<String, dynamic> data) async {
    final uuid = data['id'] as String? ?? data['uuid'] as String;
    final name = data['name'] as String? ?? '';
    final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0;
    final weight = (data['foodStats']?['weight'] as num?)?.toDouble() ?? (data['weight'] as num?)?.toDouble() ?? 0.0;

    final existing = await (select(globalDietFoods)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();

    final companion = GlobalDietFoodsCompanion(
      uuid: Value(uuid),
      name: Value(name),
      calories: Value(calories),
      weight: Value(weight),
      cloudSyncStatus: const Value(0),
      updatedAt: Value(DateTime.now()),
    );

    if (existing == null) {
      await into(globalDietFoods).insert(companion);
    } else {
      await (update(globalDietFoods)..where((t) => t.uuid.equals(uuid))).write(companion);
    }
  }
}
