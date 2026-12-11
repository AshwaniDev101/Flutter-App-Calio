import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../core/helpers/timestamp_helper.dart';
import '../../../core/utils/logger.dart';
import '../../../features/home/models/food_stats.dart';
import '../local_database.dart';
import 'consumed_food_history_table.dart';

part 'consumed_food_history_dao.g.dart';

final consumedFoodHistoryDaoProvider = Provider((ref) {
  return ref.watch(localDatabaseProvider).consumedFoodHistoryDao;
});

@DriftAccessor(tables: [ConsumedFoodHistory])
class ConsumedFoodHistoryDao extends DatabaseAccessor<LocalDatabase> with _$ConsumedFoodHistoryDaoMixin {
  ConsumedFoodHistoryDao(super.db);

  Stream<List<ConsumedFoodHistoryEntry>> watchConsumedFoodForDay(DateTime dateTime) {
    final start = DateTimeHelper.startOfDay(dateTime);
    final end = DateTimeHelper.endOfDay(dateTime);
    return (select(consumedFoodHistory)
          ..where((t) => t.consumedAt.isBetweenValues(start, end) & t.deletedAt.isNull() & t.isHardDeleted.equals(false)))
        .watch();
  }

  Stream<FoodStats?> watchDayStats(DateTime date) {
    final start = DateTimeHelper.startOfDay(date);
    final end = DateTimeHelper.endOfDay(date);
    return (select(consumedFoodHistory)
          ..where((t) => t.consumedAt.isBetweenValues(start, end) & t.deletedAt.isNull() & t.isHardDeleted.equals(false)))
        .watch()
        .map((entries) {
      double total = 0.0;
      for (final item in entries) {
        total += item.quantity * item.calories;
      }
      return FoodStats(calories: total);
    });
  }

  Stream<List<DailyFoodStat>> watchYearStats(int year) {
    final startOfYear = DateTime(year, 1, 1);
    final startOfNextYear = DateTime(year + 1, 1, 1);
    return (select(consumedFoodHistory)
          ..where((t) =>
              t.consumedAt.isBiggerOrEqualValue(startOfYear) &
              t.consumedAt.isSmallerThanValue(startOfNextYear) &
              t.deletedAt.isNull() &
              t.isHardDeleted.equals(false)))
        .watch()
        .map((entries) {
      final Map<String, double> totalsByDate = {};

      for (final item in entries) {
        final dateKey = DateTimeHelper.toIsoDateString(item.consumedAt);
        totalsByDate[dateKey] = (totalsByDate[dateKey] ?? 0.0) + (item.quantity * item.calories);
      }

      final list = totalsByDate.entries
          .map((e) => DailyFoodStat(date: e.key, totalCalories: e.value))
          .toList();
      list.sort((a, b) => a.date.compareTo(b.date));
      return list;
    });
  }

  Future<List<ConsumedFoodHistoryEntry>> getPendingCloudConsumedFoods() {
    return (select(consumedFoodHistory)..where((t) => t.cloudSyncStatus.equals(1))).get();
  }

  Future<List<ConsumedFoodHistoryEntry>> getAllConsumedFoods() {
    return select(consumedFoodHistory).get();
  }

  Future<void> importConsumedFoods(List<ConsumedFoodHistoryEntry> entries) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(consumedFoodHistory, entries);
    });
  }

  Future<void> changeConsumedCount({
    required String depositoryFoodId,
    required String name,
    required double itemCalories,
    required double itemMeasurementValue,
    required String itemMeasurementType,
    required double itemPrice,
    required String itemCurrency,
    required double deltaCount,
    required DateTime dateTime,
  }) async {
    await transaction(() async {
      final start = DateTimeHelper.startOfDay(dateTime);
      final end = DateTimeHelper.endOfDay(dateTime);

      final existingList = await (select(consumedFoodHistory)
            ..where((t) =>
                (t.depositoryFoodId.equals(depositoryFoodId) | t.uuid.equals(depositoryFoodId)) &
                t.consumedAt.isBetweenValues(start, end) &
                t.isHardDeleted.equals(false))
            ..orderBy([(t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc)]))
          .get();

      final activeEntries = existingList.where((e) => e.deletedAt == null).toList();
      final totalCurrentQuantity = activeEntries.fold<double>(0.0, (sum, e) => sum + e.quantity);
      final newTotalQuantity = totalCurrentQuantity + deltaCount;

      AppLogger.d("ConsumedFoodHistoryDao: Changing count for depositoryFoodId '$depositoryFoodId' ('$name'). Current: $totalCurrentQuantity, Delta: $deltaCount, New: $newTotalQuantity");

      if (newTotalQuantity <= 0) {
        final now = DateTime.now();
        for (final entry in activeEntries) {
          await (update(consumedFoodHistory)..where((t) => t.uuid.equals(entry.uuid))).write(
            ConsumedFoodHistoryCompanion(
              quantity: const Value(0.0),
              deletedAt: Value(now),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(now),
            ),
          );
        }
      } else {
        final now = DateTime.now();
        if (activeEntries.isNotEmpty) {
          final mainEntry = activeEntries.first;

          await (update(consumedFoodHistory)..where((t) => t.uuid.equals(mainEntry.uuid))).write(
            ConsumedFoodHistoryCompanion(
              quantity: Value(newTotalQuantity),
              deletedAt: const Value(null),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(now),
            ),
          );

          for (var i = 1; i < activeEntries.length; i++) {
            await (update(consumedFoodHistory)..where((t) => t.uuid.equals(activeEntries[i].uuid))).write(
              ConsumedFoodHistoryCompanion(
                quantity: const Value(0.0),
                deletedAt: Value(now),
                cloudSyncStatus: const Value(1),
                updatedAt: Value(now),
              ),
            );
          }
        } else if (existingList.isNotEmpty) {
          final softDeletedEntry = existingList.first;
          await (update(consumedFoodHistory)..where((t) => t.uuid.equals(softDeletedEntry.uuid))).write(
            ConsumedFoodHistoryCompanion(
              quantity: Value(newTotalQuantity),
              deletedAt: const Value(null),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(now),
            ),
          );
        } else {
          final newUuid = const Uuid().v4();
          AppLogger.d("ConsumedFoodHistoryDao: Inserting new consumed entry for '$name' with quantity $newTotalQuantity (uuid: $newUuid)");
          await into(consumedFoodHistory).insert(
            ConsumedFoodHistoryCompanion(
              uuid: Value(newUuid),
              depositoryFoodId: Value(depositoryFoodId),
              name: Value(name),
              calories: Value(itemCalories),
              measurementValue: Value(itemMeasurementValue),
              measurementType: Value(itemMeasurementType),
              price: Value(itemPrice),
              currency: Value(itemCurrency),
              quantity: Value(newTotalQuantity),
              consumedAt: Value(dateTime),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(now),
            ),
          );
        }
      }
    });
  }

  Future<void> markAsCloudSynced(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    await transaction(() async {
      await (update(consumedFoodHistory)..where((t) => t.uuid.isIn(uuids)))
          .write(const ConsumedFoodHistoryCompanion(cloudSyncStatus: Value(0)));
      await (delete(consumedFoodHistory)..where((t) => t.uuid.isIn(uuids) & t.isHardDeleted.equals(true))).go();
    });
  }

  Future<void> softDeleteConsumedFood(String uuid) async {
    final existing = await (select(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();
    if (existing == null) return;
    AppLogger.d("ConsumedFoodHistoryDao: Soft-deleting consumed entry (uuid: $uuid)");
    await (update(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).write(
      ConsumedFoodHistoryCompanion(
        deletedAt: Value(DateTime.now()),
        isHardDeleted: const Value(false),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> softDeleteConsumedByDepositoryId(String depositoryFoodId) async {
    await transaction(() async {
      final items = await (select(consumedFoodHistory)
            ..where((t) => (t.depositoryFoodId.equals(depositoryFoodId) | t.uuid.equals(depositoryFoodId)) & t.deletedAt.isNull()))
          .get();

      if (items.isEmpty) return;

      final now = DateTime.now();
      AppLogger.d("ConsumedFoodHistoryDao: Soft-deleting ${items.length} active consumed log entries for depositoryFoodId '$depositoryFoodId'");

      await (update(consumedFoodHistory)
            ..where((t) => (t.depositoryFoodId.equals(depositoryFoodId) | t.uuid.equals(depositoryFoodId)) & t.deletedAt.isNull()))
          .write(
        ConsumedFoodHistoryCompanion(
          quantity: const Value(0.0),
          deletedAt: Value(now),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> deleteFoodStatsForDay(DateTime dateTime) async {
    final start = DateTimeHelper.startOfDay(dateTime);
    final end = DateTimeHelper.endOfDay(dateTime);
    final now = DateTime.now();

    AppLogger.d("ConsumedFoodHistoryDao: Soft-deleting all consumed history entries for day ${DateTimeHelper.toIsoDateString(dateTime)}");

    await (update(consumedFoodHistory)
          ..where((t) => t.consumedAt.isBetweenValues(start, end) & t.deletedAt.isNull()))
        .write(
      ConsumedFoodHistoryCompanion(
        quantity: const Value(0.0),
        deletedAt: Value(now),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> restoreConsumedFood(String uuid) async {
    final existing = await (select(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();
    if (existing == null) return;
    AppLogger.d("ConsumedFoodHistoryDao: Restoring consumed entry (uuid: $uuid)");
    await (update(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).write(
      ConsumedFoodHistoryCompanion(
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
    await transaction(() async {
      await (update(consumedFoodHistory)..where((t) => t.uuid.isIn(uuids))).write(
        ConsumedFoodHistoryCompanion(
          isHardDeleted: const Value(true),
          deletedAt: Value(now),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> upsertConsumedFoodFromCloud(Map<String, dynamic> data) async {
    final uuid = data['id'] as String? ?? data['uuid'] as String?;
    if (uuid == null) return;

    final existing = await (select(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();

    if (existing != null && existing.cloudSyncStatus == 1) {
      AppLogger.d("ConsumedFoodHistoryDao: Skipped remote cloud pull for uuid '$uuid' - local record has pending unsynced changes");
      return;
    }

    final isHardDeleted = data['isHardDeleted'] as bool? ?? false;
    final DateTime? deletedAt = TimestampHelper.parseToDateTime(data['deletedAt']);

    if (isHardDeleted || deletedAt != null) {
      if (existing != null) {
        AppLogger.d("ConsumedFoodHistoryDao: Cloud pull indicates deletion for uuid '$uuid' (deletedAt: $deletedAt)");
        await (update(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).write(
          ConsumedFoodHistoryCompanion(
            quantity: const Value(0.0),
            deletedAt: Value(deletedAt ?? DateTime.now()),
            cloudSyncStatus: const Value(0),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
      return;
    }

    final depositoryFoodId = data['depositoryFoodId'] as String? ?? data['globalFoodId'] as String?;
    final name = data['name'] as String? ?? '';
    final quantity = (data['quantity'] as num?)?.toDouble() ?? (data['count'] as num?)?.toDouble() ?? 1.0;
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
    final rawConsumedAt = data['consumedAt'] ?? data['createdAt'];
    final DateTime consumedAt = TimestampHelper.parseToDateTime(rawConsumedAt) ?? DateTime.now();

    // Skip redundant database writes if local record is already identical
    if (existing != null &&
        existing.cloudSyncStatus == 0 &&
        existing.quantity == quantity &&
        existing.depositoryFoodId == depositoryFoodId &&
        existing.name == name &&
        existing.measurementValue == measurementValue &&
        existing.measurementType == measurementType &&
        existing.price == price &&
        existing.currency == currency &&
        existing.deletedAt == deletedAt) {
      return;
    }

    AppLogger.d("ConsumedFoodHistoryDao: Upserting consumed item '$name' ($quantity qty, depositoryFoodId: $depositoryFoodId, consumedAt: $consumedAt) from cloud (uuid: $uuid)");

    await into(consumedFoodHistory).insertOnConflictUpdate(
      ConsumedFoodHistoryCompanion(
        uuid: Value(uuid),
        depositoryFoodId: Value(depositoryFoodId),
        name: Value(name),
        quantity: Value(quantity),
        calories: Value(calories),
        measurementValue: Value(measurementValue),
        measurementType: Value(measurementType),
        price: Value(price),
        currency: Value(currency),
        consumedAt: Value(consumedAt),
        deletedAt: const Value(null),
        isHardDeleted: const Value(false),
        cloudSyncStatus: const Value(0),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
