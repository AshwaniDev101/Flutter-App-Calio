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
  final String name;
  final double calories;
  final double measurementValue;
  final String measurementType;
  final double price;
  final String currency;
  final double count;

  FoodItemDisplay({
    required this.id,
    required this.name,
    required this.calories,
    required this.measurementValue,
    required this.measurementType,
    required this.price,
    required this.currency,
    required this.count,
  });

  FoodItemDisplay copyWith({
    String? id,
    String? name,
    double? calories,
    double? measurementValue,
    String? measurementType,
    double? price,
    String? currency,
    double? count,
  }) {
    return FoodItemDisplay(
      id: id ?? this.id,
      name: name ?? this.name,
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

  /// Streams combined catalog items and consumed items for the active day.
  Stream<List<FoodItemDisplay>> watchMergedFoodList(DateTime dateTime) {
    final dateStr = DateTimeHelper.toIsoDateString(dateTime);

    return Rx.combineLatest2<List<DepositoryFood>, List<ConsumedFoodHistoryEntry>, List<FoodItemDisplay>>(
      _watchDepositoryDietFood(),
      _watchConsumedFood(dateTime),
      (depositoryFoodList, consumedFoodList) {
        final Map<String, double> consumedCounts = {};

        for (final c in consumedFoodList) {
          final key = (c.depositoryFoodId != null && c.depositoryFoodId!.isNotEmpty) ? c.depositoryFoodId! : c.uuid;
          consumedCounts[key] = (consumedCounts[key] ?? 0.0) + c.quantity;
        }

        final List<FoodItemDisplay> mergedList = [];

        for (final dFood in depositoryFoodList) {
          final count = consumedCounts[dFood.uuid] ?? 0.0;

          mergedList.add(
            FoodItemDisplay(
              id: dFood.uuid,
              name: dFood.name,
              calories: dFood.calories,
              measurementValue: dFood.measurementValue,
              measurementType: dFood.measurementType,
              price: dFood.price,
              currency: dFood.currency,
              count: count,
            ),
          );
        }

        return mergedList;
      },
    ).distinct(_areFoodListsEqual).doOnData((mergedList) {
      AppLogger.t("FoodManager: Streamed ${mergedList.length} total food items for $dateStr");
    });
  }

  static bool _areFoodListsEqual(List<FoodItemDisplay> a, List<FoodItemDisplay> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].count != b[i].count ||
          a[i].calories != b[i].calories ||
          a[i].measurementValue != b[i].measurementValue ||
          a[i].measurementType != b[i].measurementType ||
          a[i].price != b[i].price ||
          a[i].currency != b[i].currency ||
          a[i].name != b[i].name) {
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

  void addToAvailableFood(
    String uuid,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency,
  ) async {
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
    );
    onDataChanged?.call();
  }

  void changeConsumedCount(double deltaCount, FoodItemDisplay item, DateTime dateTime) async {
    final dateStr = DateTimeHelper.toIsoDateString(dateTime);
    AppLogger.d("FoodManager: Changing consumed quantity for item id '${item.id}' ('${item.name}') by delta $deltaCount on $dateStr");
    await _consumedFoodHistoryRepository.changeConsumedCount(
      depositoryFoodId: item.id,
      name: item.name,
      itemCalories: item.calories,
      itemMeasurementValue: item.measurementValue,
      itemMeasurementType: item.measurementType,
      itemPrice: item.price,
      itemCurrency: item.currency,
      deltaCount: deltaCount,
      date: dateTime,
    );
    onDataChanged?.call();
  }

  void removeFromAvailableFood(String id) async {
    AppLogger.d("FoodManager: Soft-deleting food item (id: $id) from depository food catalog and daily consumed logs");
    await _depositoryFoodRepository.deleteToDepositoryFoodList(id);
    await _consumedFoodHistoryRepository.softDeleteConsumedByDepositoryId(id);
    onDataChanged?.call();
  }

  void restoreFood(String id) async {
    AppLogger.d("FoodManager: Restoring food item (id: $id) from trash");
    await _depositoryFoodRepository.restoreDepositoryFood(id);
    onDataChanged?.call();
  }

  void hardDeleteFoods(Iterable<String> ids) async {
    AppLogger.d("FoodManager: Hard-deleting ${ids.length} food item(s) from trash");
    await _depositoryFoodRepository.hardDeleteDepositoryFood(ids);
    onDataChanged?.call();
  }

  void emptyTrash() async {
    AppLogger.d("FoodManager: Emptying trash");
    await _depositoryFoodRepository.emptyTrash();
    onDataChanged?.call();
  }

  Stream<List<DepositoryFood>> watchTrashDepositoryFoods() {
    return _depositoryFoodRepository.watchTrashDepositoryFoodList();
  }

  void updateAvailableFood(
    String id,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency,
  ) async {
    AppLogger.d(
      "FoodManager: Updated food item '$name' to $calories kcal, $measurementValue $measurementType, $currency$price (id: $id)",
    );
    await _depositoryFoodRepository.updateToDepositoryFoodList(
      id,
      name,
      calories,
      measurementValue,
      measurementType,
      price,
      currency,
    );
    onDataChanged?.call();
  }
}
