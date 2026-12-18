import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../core/helpers/timestamp_helper.dart';
import '../../../core/models/food_stats.dart';
import '../../../core/utils/logger.dart';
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
              t.isHardDeleted.equals(false) &
              t.quantity.isBiggerThanValue(0.0)))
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

  Future<bool> _matchesActiveCatalogItem(ConsumedFoodHistoryEntry entry) async {
    final depId = entry.depositoryFoodId?.trim();
    if (depId == null || depId.isEmpty) return false;
    final catalogItem = await (select(attachedDatabase.depositoryFoods)
          ..where((t) =>
              t.uuid.equals(depId) &
              t.deletedAt.isNull() &
              t.isHardDeleted.equals(false)))
        .getSingleOrNull();
    if (catalogItem == null) return false;
    return catalogItem.name == entry.name &&
        catalogItem.description == entry.description &&
        catalogItem.calories == entry.calories &&
        catalogItem.measurementValue == entry.measurementValue &&
        catalogItem.measurementType == entry.measurementType &&
        catalogItem.price == entry.price &&
        catalogItem.currency == entry.currency;
  }

  Future<void> changeConsumedCount({
    String? consumedEntryUuid,
    String? depositoryFoodId,
    required String name,
    String itemDescription = '',
    required double itemCalories,
    required double itemMeasurementValue,
    required String itemMeasurementType,
    required double itemPrice,
    required String itemCurrency,
    required double deltaCount,
    required DateTime dateTime,
    bool? softDeleteOnZero = true,
  }) async {
    await transaction(() async {
      final start = DateTimeHelper.startOfDay(dateTime);
      final end = DateTimeHelper.endOfDay(dateTime);
      final now = DateTime.now();

      if (consumedEntryUuid != null && consumedEntryUuid.isNotEmpty) {
        final existing = await (select(consumedFoodHistory)
              ..where((t) => t.uuid.equals(consumedEntryUuid) & t.isHardDeleted.equals(false)))
            .getSingleOrNull();

        if (existing != null) {
          final currentQty = existing.deletedAt == null ? existing.quantity : 0.0;
          final newTotalQuantity = currentQty + deltaCount;

          AppLogger.d(
            "ConsumedFoodHistoryDao: Changing count for uuid '$consumedEntryUuid' ('${existing.name}'). Current: $currentQty, Delta: $deltaCount, New: $newTotalQuantity",
          );

          if (newTotalQuantity <= 0) {
            final shouldSoftDelete = softDeleteOnZero ?? await _matchesActiveCatalogItem(existing);
            await (update(consumedFoodHistory)..where((t) => t.uuid.equals(existing.uuid))).write(
              ConsumedFoodHistoryCompanion(
                quantity: const Value(0.0),
                deletedAt: shouldSoftDelete ? Value(now) : const Value(null),
                version: Value(existing.version + 1),
                cloudSyncStatus: const Value(1),
                updatedAt: Value(now),
              ),
            );
          } else {
            await (update(consumedFoodHistory)..where((t) => t.uuid.equals(existing.uuid))).write(
              ConsumedFoodHistoryCompanion(
                quantity: Value(newTotalQuantity),
                deletedAt: const Value(null),
                version: Value(existing.version + 1),
                cloudSyncStatus: const Value(1),
                updatedAt: Value(now),
              ),
            );
          }
          return;
        }
      }

      final lookupId = depositoryFoodId?.trim() ?? '';
      final existingList = lookupId.isEmpty
          ? <ConsumedFoodHistoryEntry>[]
          : await (select(consumedFoodHistory)
                ..where((t) =>
                    (t.depositoryFoodId.equals(lookupId) | t.uuid.equals(lookupId)) &
                    t.consumedAt.isBetweenValues(start, end) &
                    t.isHardDeleted.equals(false))
                ..orderBy([(t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc)]))
              .get();

      final matchingActiveEntries = existingList
          .where((e) =>
              e.deletedAt == null &&
              e.name == name &&
              e.description == itemDescription &&
              e.calories == itemCalories &&
              e.measurementValue == itemMeasurementValue &&
              e.measurementType == itemMeasurementType &&
              e.price == itemPrice &&
              e.currency == itemCurrency)
          .toList();

      final totalCurrentQuantity = matchingActiveEntries.fold<double>(0.0, (sum, e) => sum + e.quantity);
      final newTotalQuantity = totalCurrentQuantity + deltaCount;

      AppLogger.d(
        "ConsumedFoodHistoryDao: Changing count for depositoryFoodId '$lookupId' ('$name'). Current: $totalCurrentQuantity, Delta: $deltaCount, New: $newTotalQuantity",
      );

      if (newTotalQuantity <= 0) {
        for (final entry in matchingActiveEntries) {
          final shouldSoftDelete = softDeleteOnZero ?? await _matchesActiveCatalogItem(entry);
          await (update(consumedFoodHistory)..where((t) => t.uuid.equals(entry.uuid))).write(
            ConsumedFoodHistoryCompanion(
              quantity: const Value(0.0),
              deletedAt: shouldSoftDelete ? Value(now) : const Value(null),
              version: Value(entry.version + 1),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(now),
            ),
          );
        }
      } else {
        if (matchingActiveEntries.isNotEmpty) {
          final mainEntry = matchingActiveEntries.first;

          await (update(consumedFoodHistory)..where((t) => t.uuid.equals(mainEntry.uuid))).write(
            ConsumedFoodHistoryCompanion(
              quantity: Value(newTotalQuantity),
              deletedAt: const Value(null),
              version: Value(mainEntry.version + 1),
              cloudSyncStatus: const Value(1),
              updatedAt: Value(now),
            ),
          );

          for (var i = 1; i < matchingActiveEntries.length; i++) {
            final dupEntry = matchingActiveEntries[i];
            await (update(consumedFoodHistory)..where((t) => t.uuid.equals(dupEntry.uuid))).write(
              ConsumedFoodHistoryCompanion(
                quantity: const Value(0.0),
                deletedAt: Value(now),
                version: Value(dupEntry.version + 1),
                cloudSyncStatus: const Value(1),
                updatedAt: Value(now),
              ),
            );
          }
        } else {
          final softDeletedEntries = existingList.where((e) => e.deletedAt != null).toList();
          if (softDeletedEntries.isNotEmpty) {
            final softDeletedEntry = softDeletedEntries.first;
            await (update(consumedFoodHistory)..where((t) => t.uuid.equals(softDeletedEntry.uuid))).write(
              ConsumedFoodHistoryCompanion(
                name: Value(name),
                description: Value(itemDescription),
                calories: Value(itemCalories),
                measurementValue: Value(itemMeasurementValue),
                measurementType: Value(itemMeasurementType),
                price: Value(itemPrice),
                currency: Value(itemCurrency),
                quantity: Value(newTotalQuantity),
                deletedAt: const Value(null),
                version: Value(softDeletedEntry.version + 1),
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
                depositoryFoodId: Value(lookupId.isEmpty ? null : lookupId),
                name: Value(name),
                description: Value(itemDescription),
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
      }
    });
  }

  Future<String> insertLocalConsumedFood({
    String? depositoryFoodId,
    required String name,
    String description = '',
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
    required double quantity,
    required DateTime dateTime,
  }) async {
    final newUuid = const Uuid().v4();
    final now = DateTime.now();
    AppLogger.d(
      "ConsumedFoodHistoryDao: Inserting local consumed food '$name' ($calories kcal, qty: $quantity) for ${DateTimeHelper.toIsoDateString(dateTime)} (uuid: $newUuid)",
    );
    await into(consumedFoodHistory).insert(
      ConsumedFoodHistoryCompanion(
        uuid: Value(newUuid),
        depositoryFoodId: Value(depositoryFoodId),
        name: Value(name),
        description: Value(description),
        calories: Value(calories),
        measurementValue: Value(measurementValue),
        measurementType: Value(measurementType),
        price: Value(price),
        currency: Value(currency),
        quantity: Value(quantity),
        consumedAt: Value(dateTime),
        cloudSyncStatus: const Value(1),
        updatedAt: Value(now),
      ),
    );
    return newUuid;
  }

  Future<void> updateConsumedEntryDetails({
    required String uuid,
    required String name,
    String description = '',
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
  }) async {
    await transaction(() async {
      final existing = await (select(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();
      if (existing == null) return;
      final now = DateTime.now();
      AppLogger.d("ConsumedFoodHistoryDao: Updating local consumed entry '$name' to $calories kcal (uuid: $uuid)");
      await (update(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).write(
        ConsumedFoodHistoryCompanion(
          name: Value(name),
          description: Value(description),
          calories: Value(calories),
          measurementValue: Value(measurementValue),
          measurementType: Value(measurementType),
          price: Value(price),
          currency: Value(currency),
          version: Value(existing.version + 1),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> updateTodayConsumedByDepositoryId({
    required String depositoryFoodId,
    required String name,
    String description = '',
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
  }) async {
    final now = DateTime.now();
    final start = DateTimeHelper.startOfDay(now);
    final end = DateTimeHelper.endOfDay(now);

    await transaction(() async {
      final items = await (select(consumedFoodHistory)
            ..where((t) =>
                (t.depositoryFoodId.equals(depositoryFoodId) | t.uuid.equals(depositoryFoodId)) &
                t.consumedAt.isBetweenValues(start, end) &
                t.isHardDeleted.equals(false)))
          .get();

      for (final item in items) {
        await (update(consumedFoodHistory)..where((t) => t.uuid.equals(item.uuid))).write(
          ConsumedFoodHistoryCompanion(
            name: Value(name),
            description: Value(description),
            calories: Value(calories),
            measurementValue: Value(measurementValue),
            measurementType: Value(measurementType),
            price: Value(price),
            currency: Value(currency),
            version: Value(item.version + 1),
            cloudSyncStatus: const Value(1),
            updatedAt: Value(now),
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
        await (update(consumedFoodHistory)..where((t) => t.uuid.isIn(uuids)))
            .write(const ConsumedFoodHistoryCompanion(cloudSyncStatus: Value(0)));
        await (delete(consumedFoodHistory)..where((t) => t.uuid.isIn(uuids) & t.isHardDeleted.equals(true))).go();
        return;
      }

      final rows = await (select(consumedFoodHistory)..where((t) => t.uuid.isIn(uuids))).get();
      final unchangedUuids = <String>[];
      for (final row in rows) {
        final pushedVersion = expectedVersions[row.uuid];
        if (pushedVersion == null || row.version == pushedVersion) {
          unchangedUuids.add(row.uuid);
        }
      }
      if (unchangedUuids.isEmpty) return;

      await (update(consumedFoodHistory)..where((t) => t.uuid.isIn(unchangedUuids)))
          .write(const ConsumedFoodHistoryCompanion(cloudSyncStatus: Value(0)));
      await (delete(consumedFoodHistory)..where((t) => t.uuid.isIn(unchangedUuids) & t.isHardDeleted.equals(true))).go();
    });
  }

  Future<void> softDeleteConsumedFood(String uuid) async {
    await transaction(() async {
      final existing = await (select(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();
      if (existing == null) return;
      final now = DateTime.now();
      AppLogger.d("ConsumedFoodHistoryDao: Soft-deleting consumed entry (uuid: $uuid)");
      await (update(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).write(
        ConsumedFoodHistoryCompanion(
          quantity: const Value(0.0),
          deletedAt: Value(now),
          isHardDeleted: const Value(false),
          version: Value(existing.version + 1),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> softDeleteTodayConsumedByDepositoryId(String depositoryFoodId) async {
    final now = DateTime.now();
    final start = DateTimeHelper.startOfDay(now);
    final end = DateTimeHelper.endOfDay(now);

    await transaction(() async {
      final items = await (select(consumedFoodHistory)
            ..where((t) =>
                (t.depositoryFoodId.equals(depositoryFoodId) | t.uuid.equals(depositoryFoodId)) &
                t.consumedAt.isBetweenValues(start, end) &
                t.deletedAt.isNull()))
          .get();

      if (items.isEmpty) return;

      AppLogger.d(
        "ConsumedFoodHistoryDao: Soft-deleting ${items.length} active today consumed log entries for depositoryFoodId '$depositoryFoodId'",
      );

      for (final item in items) {
        await (update(consumedFoodHistory)..where((t) => t.uuid.equals(item.uuid))).write(
          ConsumedFoodHistoryCompanion(
            quantity: const Value(0.0),
            deletedAt: Value(now),
            version: Value(item.version + 1),
            cloudSyncStatus: const Value(1),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<void> softDeleteConsumedByDepositoryId(String depositoryFoodId) async {
    await transaction(() async {
      final items = await (select(consumedFoodHistory)
            ..where((t) => (t.depositoryFoodId.equals(depositoryFoodId) | t.uuid.equals(depositoryFoodId)) & t.deletedAt.isNull()))
          .get();

      if (items.isEmpty) return;

      final now = DateTime.now();
      AppLogger.d("ConsumedFoodHistoryDao: Soft-deleting ${items.length} active consumed log entries for depositoryFoodId '$depositoryFoodId'");

      for (final item in items) {
        await (update(consumedFoodHistory)..where((t) => t.uuid.equals(item.uuid))).write(
          ConsumedFoodHistoryCompanion(
            quantity: const Value(0.0),
            deletedAt: Value(now),
            version: Value(item.version + 1),
            cloudSyncStatus: const Value(1),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<void> deleteFoodStatsForDay(DateTime dateTime) async {
    final start = DateTimeHelper.startOfDay(dateTime);
    final end = DateTimeHelper.endOfDay(dateTime);
    final now = DateTime.now();

    AppLogger.d("ConsumedFoodHistoryDao: Soft-deleting all consumed history entries for day ${DateTimeHelper.toIsoDateString(dateTime)}");

    await transaction(() async {
      final items = await (select(consumedFoodHistory)
            ..where((t) => t.consumedAt.isBetweenValues(start, end) & t.deletedAt.isNull()))
          .get();

      for (final item in items) {
        await (update(consumedFoodHistory)..where((t) => t.uuid.equals(item.uuid))).write(
          ConsumedFoodHistoryCompanion(
            quantity: const Value(0.0),
            deletedAt: Value(now),
            version: Value(item.version + 1),
            cloudSyncStatus: const Value(1),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<void> restoreConsumedFood(String uuid) async {
    await transaction(() async {
      final existing = await (select(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();
      if (existing == null) return;
      AppLogger.d("ConsumedFoodHistoryDao: Restoring consumed entry (uuid: $uuid)");
      await (update(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).write(
        ConsumedFoodHistoryCompanion(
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
      final rows = await (select(consumedFoodHistory)..where((t) => t.uuid.isIn(uuids))).get();
      for (final row in rows) {
        await (update(consumedFoodHistory)..where((t) => t.uuid.equals(row.uuid))).write(
          ConsumedFoodHistoryCompanion(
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

  Future<void> upsertConsumedFoodFromCloud(Map<String, dynamic> data) async {
    final uuid = data['id'] as String? ?? data['uuid'] as String?;
    if (uuid == null) return;

    final existing = await (select(consumedFoodHistory)..where((t) => t.uuid.equals(uuid))).getSingleOrNull();

    if (existing != null && existing.cloudSyncStatus == 1) {
      AppLogger.d("ConsumedFoodHistoryDao: Skipped remote cloud pull for uuid '$uuid' - local record has pending unsynced changes");
      return;
    }

    final DateTime? remoteUpdatedAt =
        TimestampHelper.parseToDateTime(data['updatedAt'] ?? data['lastUpdatedAt']);

    if (existing != null &&
        remoteUpdatedAt != null &&
        remoteUpdatedAt.isBefore(existing.updatedAt)) {
      AppLogger.d("ConsumedFoodHistoryDao: Skipped stale remote cloud pull for uuid '$uuid' (remoteUpdatedAt: $remoteUpdatedAt < local: ${existing.updatedAt})");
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
            isHardDeleted: Value(isHardDeleted),
            cloudSyncStatus: const Value(0),
            updatedAt: Value(remoteUpdatedAt ?? DateTime.now()),
          ),
        );
      }
      return;
    }

    final foodStats = data['foodStats'] is Map ? data['foodStats'] as Map : null;
    final rawName = (data['name'] as String? ?? '').trim();
    if (rawName.isEmpty) {
      AppLogger.w("ConsumedFoodHistoryDao: Skipping remote consumed item with empty name (uuid: $uuid)");
      return;
    }
    final name = rawName.length > 255 ? rawName.substring(0, 255) : rawName;
    if (rawName.length > 255) {
      AppLogger.w("ConsumedFoodHistoryDao: Truncated remote consumed item name exceeding 255 chars (uuid: $uuid)");
    }

    final depositoryFoodId = data['depositoryFoodId'] as String? ?? data['globalFoodId'] as String?;
    final description = (data['description'] as String?) ??
        (foodStats?['description'] as String?) ??
        '';
    final quantity = (data['quantity'] as num?)?.toDouble() ?? (data['count'] as num?)?.toDouble() ?? 1.0;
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
    final rawConsumedAt = data['consumedAt'] ?? data['createdAt'];
    final DateTime consumedAt = TimestampHelper.parseToDateTime(rawConsumedAt) ?? DateTime.now();

    // Skip redundant database writes if local record is already identical
    if (existing != null &&
        existing.cloudSyncStatus == 0 &&
        existing.quantity == quantity &&
        existing.depositoryFoodId == depositoryFoodId &&
        existing.name == name &&
        existing.description == description &&
        existing.calories == calories &&
        existing.measurementValue == measurementValue &&
        existing.measurementType == measurementType &&
        existing.price == price &&
        existing.currency == currency &&
        existing.consumedAt == consumedAt &&
        existing.deletedAt == deletedAt) {
      return;
    }

    AppLogger.d("ConsumedFoodHistoryDao: Upserting consumed item '$name' ($quantity qty, depositoryFoodId: $depositoryFoodId, consumedAt: $consumedAt) from cloud (uuid: $uuid)");

    await into(consumedFoodHistory).insertOnConflictUpdate(
      ConsumedFoodHistoryCompanion(
        uuid: Value(uuid),
        depositoryFoodId: Value(depositoryFoodId),
        name: Value(name),
        description: Value(description),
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
        updatedAt: Value(remoteUpdatedAt ?? DateTime.now()),
      ),
    );
  }
}
