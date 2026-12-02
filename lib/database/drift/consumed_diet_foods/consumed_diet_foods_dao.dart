import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../daily_food_stats/daily_food_stats_table.dart';
import '../local_database.dart';
import 'consumed_diet_foods_table.dart';

part 'consumed_diet_foods_dao.g.dart';

final consumedDietFoodsDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).consumedDietFoodsDao;
});

@DriftAccessor(tables: [ConsumedDietFoods, DailyFoodStats])
class ConsumedDietFoodsDao extends DatabaseAccessor<LocalDatabase> with _$ConsumedDietFoodsDaoMixin {
  ConsumedDietFoodsDao(super.db);

  Stream<List<ConsumedDietFood>> watchConsumedFoodForDay(DateTime dateTime) {
    final start = DateTimeHelper.startOfDay(dateTime);
    final end = DateTimeHelper.endOfDay(dateTime);
    return (select(consumedDietFoods)
          ..where((t) => t.consumedAt.isBetweenValues(start, end) & t.deletedAt.isNull() & t.isHardDeleted.equals(false)))
        .watch();
  }

  Future<List<ConsumedDietFood>> getPendingCloudConsumedFoods() {
    return (select(consumedDietFoods)..where((t) => t.cloudSyncStatus.equals(1))).get();
  }

  Future<void> changeConsumedCount({
    required String globalFoodId,
    required String name,
    required double itemCalories,
    required double itemWeight,
    required double deltaCount,
    required DateTime dateTime,
  }) async {
    await transaction(() async {
      final start = DateTimeHelper.startOfDay(dateTime);
      final end = DateTimeHelper.endOfDay(dateTime);

      final existing = await (select(consumedDietFoods)
            ..where((t) => t.globalFoodId.equals(globalFoodId) & t.consumedAt.isBetweenValues(start, end) & t.deletedAt.isNull() & t.isHardDeleted.equals(false)))
          .getSingleOrNull();

      final currentQuantity = existing?.quantity ?? 0.0;
      final newQuantity = currentQuantity + deltaCount;

      if (newQuantity <= 0) {
        if (existing != null) {
          await (update(consumedDietFoods)..where((t) => t.uuid.equals(existing.uuid))).write(
            ConsumedDietFoodsCompanion(
              deletedAt: Value(DateTime.now()),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(DateTime.now()),
            ),
          );
        }
      } else {
        if (existing != null) {
          await (update(consumedDietFoods)..where((t) => t.uuid.equals(existing.uuid))).write(
            ConsumedDietFoodsCompanion(
              quantity: Value(newQuantity),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(DateTime.now()),
            ),
          );
        } else {
          final newUuid = const Uuid().v4();
          await into(consumedDietFoods).insert(
            ConsumedDietFoodsCompanion(
              uuid: Value(newUuid),
              globalFoodId: Value(globalFoodId),
              name: Value(name),
              calories: Value(itemCalories),
              weight: Value(itemWeight),
              quantity: Value(newQuantity),
              consumedAt: Value(dateTime),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(DateTime.now()),
            ),
          );
        }
      }

      await _recalculateDayStats(dateTime);
    });
  }

  Future<void> _recalculateDayStats(DateTime dateTime) async {
    final start = DateTimeHelper.startOfDay(dateTime);
    final end = DateTimeHelper.endOfDay(dateTime);

    final activeConsumed = await (select(consumedDietFoods)
          ..where((t) => t.consumedAt.isBetweenValues(start, end) & t.deletedAt.isNull() & t.isHardDeleted.equals(false)))
        .get();

    double total = 0.0;
    for (final item in activeConsumed) {
      total += item.quantity * item.calories;
    }

    final dateKey = DateTimeHelper.toIsoDateString(dateTime);

    await into(dailyFoodStats).insertOnConflictUpdate(
      DailyFoodStatsCompanion(
        date: Value(dateKey),
        totalCalories: Value(total),
        cloudSyncStatus: const Value(1),
        lastUpdatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> markAsCloudSynced(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    await (update(consumedDietFoods)..where((t) => t.uuid.isIn(uuids)))
        .write(const ConsumedDietFoodsCompanion(cloudSyncStatus: Value(0)));
  }

  Future<void> upsertConsumedFoodFromCloud(Map<String, dynamic> data) async {
    final uuid = data['id'] as String? ?? data['uuid'] as String;
    final globalFoodId = data['globalFoodId'] as String?;
    final name = data['name'] as String? ?? '';
    final quantity = (data['quantity'] as num?)?.toDouble() ?? (data['count'] as num?)?.toDouble() ?? 1.0;
    final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0;
    final weight = (data['foodStats']?['weight'] as num?)?.toDouble() ?? (data['weight'] as num?)?.toDouble() ?? 0.0;
    final rawConsumedAt = data['consumedAt'] ?? data['createdAt'];
    final consumedAt = (rawConsumedAt is DateTime)
        ? rawConsumedAt
        : DateTime.tryParse(rawConsumedAt?.toString() ?? '') ?? DateTime.now();

    await into(consumedDietFoods).insertOnConflictUpdate(
      ConsumedDietFoodsCompanion(
        uuid: Value(uuid),
        globalFoodId: Value(globalFoodId),
        name: Value(name),
        quantity: Value(quantity),
        calories: Value(calories),
        weight: Value(weight),
        consumedAt: Value(consumedAt),
        cloudSyncStatus: const Value(0),
        updatedAt: Value(DateTime.now()),
      ),
    );

    await _recalculateDayStats(consumedAt);
  }
}
