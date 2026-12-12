import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../core/utils/logger.dart';
import '../../../database/drift/local_database.dart';
import '../../../database/repository/consumed_food_history_repository.dart';
import '../../../database/repository/depository_food_repository.dart';
import '../../../database/repository/food_stats_history_repository.dart';
import '../models/food_stats.dart';

class FoodItemDisplay {
  final String id;
  final String? consumedEntryUuid;
  final String? depositoryFoodId;
  final String name;
  final String description;
  final double calories;
  final double measurementValue;
  final String measurementType;
  final double price;
  final String currency;
  final double count;

  FoodItemDisplay({
    required this.id,
    this.consumedEntryUuid,
    this.depositoryFoodId,
    required this.name,
    this.description = '',
    required this.calories,
    required this.measurementValue,
    required this.measurementType,
    required this.price,
    required this.currency,
    required this.count,
  });

  bool get isLoggedOnDay => consumedEntryUuid != null;
  bool get isCatalogOnly => consumedEntryUuid == null;

  FoodItemDisplay copyWith({
    String? id,
    String? consumedEntryUuid,
    String? depositoryFoodId,
    String? name,
    String? description,
    double? calories,
    double? measurementValue,
    String? measurementType,
    double? price,
    String? currency,
    double? count,
  }) {
    return FoodItemDisplay(
      id: id ?? this.id,
      consumedEntryUuid: consumedEntryUuid ?? this.consumedEntryUuid,
      depositoryFoodId: depositoryFoodId ?? this.depositoryFoodId,
      name: name ?? this.name,
      description: description ?? this.description,
      calories: calories ?? this.calories,
      measurementValue: measurementValue ?? this.measurementValue,
      measurementType: measurementType ?? this.measurementType,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      count: count ?? this.count,
    );
  }
}

class FoodManager {
  FoodManager._internal();

  static final FoodManager _instance = FoodManager._internal();

  static FoodManager get instance => _instance;

  final _depositoryFoodRepository = DepositoryFoodRepository.instance;
  final _foodStatsHistoryRepository = FoodStatsHistoryRepository.instance;
  final _consumedFoodHistoryRepository = ConsumedFoodHistoryRepository.instance;

  VoidCallback? onDataChanged;

  void clearCache() {}

  /// Merges the day's consumed food snapshots with the current catalog.
  ///
  /// 1. Every active consumed snapshot for the day is emitted with its own
  ///    stored metadata (name, calories, weight, price, quantity).
  /// 2. Catalog items are appended only if no active consumed snapshot already
  ///    represents that exact catalog item (same depositoryFoodId and identical
  ///    food fields). If a catalog item was edited since it was logged on a
  ///    previous day, both the historical snapshot and the updated catalog item
  ///    appear without overwriting each other.
  static List<FoodItemDisplay> mergeFoodLists(
    List<DepositoryFood> depositoryFoodList,
    List<ConsumedFoodHistoryEntry> consumedFoodList,
  ) {
    final List<FoodItemDisplay> mergedList = [];

    for (final c in consumedFoodList) {
      mergedList.add(
        FoodItemDisplay(
          id: c.uuid,
          consumedEntryUuid: c.uuid,
          depositoryFoodId: c.depositoryFoodId,
          name: c.name,
          description: c.description,
          calories: c.calories,
          measurementValue: c.measurementValue,
          measurementType: c.measurementType,
          price: c.price,
          currency: c.currency,
          count: c.quantity,
        ),
      );
    }

    for (final dFood in depositoryFoodList) {
      final hasIdenticalSnapshot = consumedFoodList.any((c) {
        final linkedId = (c.depositoryFoodId != null && c.depositoryFoodId!.isNotEmpty)
            ? c.depositoryFoodId!
            : c.uuid;
        return linkedId == dFood.uuid &&
            c.name == dFood.name &&
            c.description == dFood.description &&
            c.calories == dFood.calories &&
            c.measurementValue == dFood.measurementValue &&
            c.measurementType == dFood.measurementType &&
            c.price == dFood.price &&
            c.currency == dFood.currency;
      });

      if (!hasIdenticalSnapshot) {
        mergedList.add(
          FoodItemDisplay(
            id: dFood.uuid,
            consumedEntryUuid: null,
            depositoryFoodId: dFood.uuid,
            name: dFood.name,
            description: dFood.description,
            calories: dFood.calories,
            measurementValue: dFood.measurementValue,
            measurementType: dFood.measurementType,
            price: dFood.price,
            currency: dFood.currency,
            count: 0.0,
          ),
        );
      }
    }

    return mergedList;
  }

  /// Streams combined catalog items and consumed items for the active day.
  Stream<List<FoodItemDisplay>> watchMergedFoodList(DateTime dateTime) {
    final dateStr = DateTimeHelper.toIsoDateString(dateTime);

    return Rx.combineLatest2<List<DepositoryFood>, List<ConsumedFoodHistoryEntry>, List<FoodItemDisplay>>(
      _watchDepositoryDietFood(),
      _watchConsumedFood(dateTime),
      mergeFoodLists,
    ).distinct(_areFoodListsEqual).doOnData((mergedList) {
      AppLogger.t("FoodManager: Streamed ${mergedList.length} total food items for $dateStr");
    });
  }

  static bool _areFoodListsEqual(List<FoodItemDisplay> a, List<FoodItemDisplay> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].consumedEntryUuid != b[i].consumedEntryUuid ||
          a[i].depositoryFoodId != b[i].depositoryFoodId ||
          a[i].count != b[i].count ||
          a[i].calories != b[i].calories ||
          a[i].measurementValue != b[i].measurementValue ||
          a[i].measurementType != b[i].measurementType ||
          a[i].price != b[i].price ||
          a[i].currency != b[i].currency ||
          a[i].name != b[i].name ||
          a[i].description != b[i].description) {
        return false;
      }
    }
    return true;
  }

  Stream<List<DepositoryFood>> _watchDepositoryDietFood() {
    return _depositoryFoodRepository.watchDepositoryFoodList();
  }

  Stream<List<ConsumedFoodHistoryEntry>> _watchConsumedFood(DateTime dateTime) {
    return _consumedFoodHistoryRepository.watchConsumedFood(dateTime);
  }

  Future<List<DepositoryFood>> searchDepositoryFoods(String query) {
    return _depositoryFoodRepository.searchDepositoryFoods(query);
  }

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime dateTime) {
    return _foodStatsHistoryRepository.watchCurrentDayDashboardFoodStats(dateTime);
  }

  Future<void> addFoodForDate(
    DateTime dateTime,
    String uuid,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency, {
    String description = '',
  }) async {
    final isToday = DateTimeHelper.isSameDate(dateTime, DateTime.now());
    if (isToday) {
      await addToAvailableFood(
        uuid,
        name,
        calories,
        measurementValue,
        measurementType,
        price,
        currency,
        description: description,
      );
      return;
    }

    AppLogger.d(
      "FoodManager: Added local food item '$name' ($calories kcal) for ${DateTimeHelper.toIsoDateString(dateTime)} without modifying catalog",
    );
    await _consumedFoodHistoryRepository.insertLocalConsumedFood(
      depositoryFoodId: null,
      name: name,
      description: description,
      calories: calories,
      measurementValue: measurementValue,
      measurementType: measurementType,
      price: price,
      currency: currency,
      quantity: 1.0,
      date: dateTime,
    );
    onDataChanged?.call();
  }

  Future<void> addToAvailableFood(
    String uuid,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency, {
    String description = '',
  }) async {
    AppLogger.d(
      "FoodManager: Added new depository food item '$name' ($measurementValue $measurementType, $currency$price) with $calories kcal (id: $uuid)",
    );
    await _depositoryFoodRepository.addToDepositoryFoodList(
      uuid,
      name,
      calories,
      measurementValue,
      measurementType,
      price,
      currency,
      description: description,
    );
    onDataChanged?.call();
  }

  Future<void> changeConsumedCount(double deltaCount, FoodItemDisplay item, DateTime dateTime) async {
    final dateStr = DateTimeHelper.toIsoDateString(dateTime);
    final isToday = DateTimeHelper.isSameDate(dateTime, DateTime.now());
    final depositoryId = item.depositoryFoodId ?? (item.isCatalogOnly ? item.id : null);

    AppLogger.d(
      "FoodManager: Changing consumed quantity for item id '${item.id}' ('${item.name}') by delta $deltaCount on $dateStr",
    );
    await _consumedFoodHistoryRepository.changeConsumedCount(
      consumedEntryUuid: item.consumedEntryUuid,
      depositoryFoodId: depositoryId,
      name: item.name,
      itemDescription: item.description,
      itemCalories: item.calories,
      itemMeasurementValue: item.measurementValue,
      itemMeasurementType: item.measurementType,
      itemPrice: item.price,
      itemCurrency: item.currency,
      deltaCount: deltaCount,
      date: dateTime,
      softDeleteOnZero: isToday ? true : null,
    );
    onDataChanged?.call();
  }

  Future<void> deleteFoodForDate(DateTime dateTime, FoodItemDisplay item) async {
    final isToday = DateTimeHelper.isSameDate(dateTime, DateTime.now());

    if (isToday) {
      final catalogId = item.depositoryFoodId ?? (item.isCatalogOnly ? item.id : null);
      if (catalogId != null && catalogId.isNotEmpty) {
        await removeFromAvailableFood(catalogId);
      } else if (item.consumedEntryUuid != null) {
        await _consumedFoodHistoryRepository.softDeleteConsumedFood(item.consumedEntryUuid!);
        onDataChanged?.call();
      }
      return;
    }

    // Past/non-today dates: never touch the global catalog.
    if (item.consumedEntryUuid != null) {
      AppLogger.d(
        "FoodManager: Soft-deleting local consumed food '${item.name}' (uuid: ${item.consumedEntryUuid}) for ${DateTimeHelper.toIsoDateString(dateTime)}",
      );
      await _consumedFoodHistoryRepository.softDeleteConsumedFood(item.consumedEntryUuid!);
      onDataChanged?.call();
    }
  }

  Future<void> removeFromAvailableFood(String id) async {
    AppLogger.d("FoodManager: Soft-deleting food item (id: $id) from depository food catalog and today's consumed logs");
    await _depositoryFoodRepository.runInTransaction(() async {
      await _depositoryFoodRepository.deleteToDepositoryFoodList(id);
      await _consumedFoodHistoryRepository.softDeleteTodayConsumedByDepositoryId(id);
    });
    onDataChanged?.call();
  }

  Future<void> restoreFood(String id) async {
    AppLogger.d("FoodManager: Restoring food item (id: $id) from trash");
    await _depositoryFoodRepository.restoreDepositoryFood(id);
    onDataChanged?.call();
  }

  Future<void> hardDeleteFoods(Iterable<String> ids) async {
    AppLogger.d("FoodManager: Hard-deleting ${ids.length} food item(s) from trash");
    await _depositoryFoodRepository.hardDeleteDepositoryFood(ids);
    onDataChanged?.call();
  }

  Future<void> emptyTrash() async {
    AppLogger.d("FoodManager: Emptying trash");
    await _depositoryFoodRepository.emptyTrash();
    onDataChanged?.call();
  }

  Stream<List<DepositoryFood>> watchTrashDepositoryFoods() {
    return _depositoryFoodRepository.watchTrashDepositoryFoodList();
  }

  Future<void> updateFoodForDate(
    DateTime dateTime,
    FoodItemDisplay existingItem,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency, {
    String description = '',
  }) async {
    final isToday = DateTimeHelper.isSameDate(dateTime, DateTime.now());

    if (isToday) {
      final catalogId = existingItem.depositoryFoodId ?? (existingItem.isCatalogOnly ? existingItem.id : null);
      if (catalogId != null && catalogId.isNotEmpty) {
        await updateAvailableFood(
          catalogId,
          name,
          calories,
          measurementValue,
          measurementType,
          price,
          currency,
          description: description,
        );
      } else if (existingItem.consumedEntryUuid != null) {
        await _consumedFoodHistoryRepository.updateConsumedEntryDetails(
          uuid: existingItem.consumedEntryUuid!,
          name: name,
          description: description,
          calories: calories,
          measurementValue: measurementValue,
          measurementType: measurementType,
          price: price,
          currency: currency,
        );
        onDataChanged?.call();
      }
      return;
    }

    // Past/non-today dates: apply changes strictly locally to that date.
    if (existingItem.consumedEntryUuid != null) {
      await _consumedFoodHistoryRepository.updateConsumedEntryDetails(
        uuid: existingItem.consumedEntryUuid!,
        name: name,
        description: description,
        calories: calories,
        measurementValue: measurementValue,
        measurementType: measurementType,
        price: price,
        currency: currency,
      );
    } else {
      await _consumedFoodHistoryRepository.insertLocalConsumedFood(
        depositoryFoodId: existingItem.depositoryFoodId ?? existingItem.id,
        name: name,
        description: description,
        calories: calories,
        measurementValue: measurementValue,
        measurementType: measurementType,
        price: price,
        currency: currency,
        quantity: 0.0,
        date: dateTime,
      );
    }
    onDataChanged?.call();
  }

  Future<void> updateAvailableFood(
    String id,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency, {
    String description = '',
  }) async {
    AppLogger.d(
      "FoodManager: Updated food item '$name' to $calories kcal, $measurementValue $measurementType, $currency$price (id: $id)",
    );
    await _depositoryFoodRepository.runInTransaction(() async {
      await _depositoryFoodRepository.updateToDepositoryFoodList(
        id,
        name,
        calories,
        measurementValue,
        measurementType,
        price,
        currency,
        description: description,
      );
      await _consumedFoodHistoryRepository.updateTodayConsumedByDepositoryId(
        depositoryFoodId: id,
        name: name,
        description: description,
        calories: calories,
        measurementValue: measurementValue,
        measurementType: measurementType,
        price: price,
        currency: currency,
      );
    });
    onDataChanged?.call();
  }
}
