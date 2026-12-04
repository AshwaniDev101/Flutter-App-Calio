import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../core/utils/logger.dart';
import '../../../database/drift/local_database.dart';
import '../../../database/repository/consumed_food_history_repository.dart';
import '../../../database/repository/food_stats_history_repository.dart';
import '../../../database/repository/global_food_repository.dart';
import '../models/food_stats.dart';

class FoodItemDisplay {
  final String id;
  final String name;
  final double calories;
  final double weight;
  final double count;

  FoodItemDisplay({
    required this.id,
    required this.name,
    required this.calories,
    required this.weight,
    required this.count,
  });

  FoodItemDisplay copyWith({
    String? id,
    String? name,
    double? calories,
    double? weight,
    double? count,
  }) {
    return FoodItemDisplay(
      id: id ?? this.id,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      weight: weight ?? this.weight,
      count: count ?? this.count,
    );
  }
}

class FoodManager {
  FoodManager._internal();

  static final FoodManager _instance = FoodManager._internal();

  static FoodManager get instance => _instance;

  final _globalFoodRepository = GlobalFoodRepository.instance;
  final _foodStatsHistoryRepository = FoodStatsHistoryRepository.instance;
  final _consumedFoodHistoryRepository = ConsumedFoodHistoryRepository.instance;

  VoidCallback? onDataChanged;

  void clearCache() {}

  /// Streams combined global catalog items and consumed items for the active day.
  Stream<List<FoodItemDisplay>> watchMergedFoodList(DateTime dateTime) {
    final dateStr = DateTimeHelper.toIsoDateString(dateTime);

    return Rx.combineLatest2<List<GlobalFood>, List<ConsumedFoodHistoryEntry>, List<FoodItemDisplay>>(
      _watchGlobalDietFood(),
      _watchConsumedFood(dateTime),
      (globalFoodList, consumedFoodList) {
        final Map<String, ConsumedFoodHistoryEntry> consumedMap = {
          for (final c in consumedFoodList) (c.globalFoodId ?? c.uuid): c
        };

        final List<FoodItemDisplay> mergedList = [];

        for (final gFood in globalFoodList) {
          final consumed = consumedMap[gFood.uuid];
          final count = consumed?.quantity ?? 0.0;

          mergedList.add(
            FoodItemDisplay(
              id: gFood.uuid,
              name: gFood.name,
              calories: gFood.calories,
              weight: gFood.weight,
              count: count,
            ),
          );
        }

        mergedList.sort((a, b) => a.name.compareTo(b.name));
        AppLogger.d("FoodManager: Streamed ${mergedList.length} total food items for $dateStr (active catalog: ${globalFoodList.length}, consumed logs: ${consumedFoodList.length})");
        return mergedList;
      },
    ).distinct(_areFoodListsEqual);
  }

  static bool _areFoodListsEqual(List<FoodItemDisplay> a, List<FoodItemDisplay> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].count != b[i].count ||
          a[i].calories != b[i].calories ||
          a[i].weight != b[i].weight ||
          a[i].name != b[i].name) {
        return false;
      }
    }
    return true;
  }

  Stream<List<GlobalFood>> _watchGlobalDietFood() {
    return _globalFoodRepository.watchGlobalFoodList();
  }

  Stream<List<ConsumedFoodHistoryEntry>> _watchConsumedFood(DateTime dateTime) {
    return _consumedFoodHistoryRepository.watchConsumedFood(dateTime);
  }

  Future<List<GlobalFood>> searchGlobalFoods(String query) {
    return _globalFoodRepository.searchGlobalFoods(query);
  }

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime dateTime) {
    return _foodStatsHistoryRepository.watchCurrentDayDashboardFoodStats(dateTime);
  }

  void addToAvailableFood(String uuid, String name, double calories, double weight) async {
    AppLogger.d("FoodManager: Added new global food item '$name' ($weight g) with $calories kcal (id: $uuid)");
    await _globalFoodRepository.addToGlobalFoodList(uuid, name, calories, weight);
    onDataChanged?.call();
  }

  void changeConsumedCount(double deltaCount, FoodItemDisplay item, DateTime dateTime) async {
    final dateStr = DateTimeHelper.toIsoDateString(dateTime);
    AppLogger.d("FoodManager: Changing consumed quantity for item id '${item.id}' ('${item.name}') by delta $deltaCount on $dateStr");
    await _consumedFoodHistoryRepository.changeConsumedCount(
      globalFoodId: item.id,
      name: item.name,
      itemCalories: item.calories,
      itemWeight: item.weight,
      deltaCount: deltaCount,
      date: dateTime,
    );
    onDataChanged?.call();
  }

  void removeFromAvailableFood(String id) async {
    AppLogger.d("FoodManager: Soft-deleting food item (id: $id) from global food catalog and daily consumed logs");
    await _globalFoodRepository.deleteToGlobalFoodList(id);
    await _consumedFoodHistoryRepository.softDeleteConsumedByGlobalId(id);
    onDataChanged?.call();
  }

  void restoreFood(String id) async {
    AppLogger.d("FoodManager: Restoring food item (id: $id) from trash");
    await _globalFoodRepository.restoreGlobalFood(id);
    onDataChanged?.call();
  }

  void hardDeleteFoods(Iterable<String> ids) async {
    AppLogger.d("FoodManager: Hard-deleting ${ids.length} food item(s) from trash");
    await _globalFoodRepository.hardDeleteGlobalFood(ids);
    onDataChanged?.call();
  }

  void emptyTrash() async {
    AppLogger.d("FoodManager: Emptying trash");
    await _globalFoodRepository.emptyTrash();
    onDataChanged?.call();
  }

  Stream<List<GlobalFood>> watchTrashGlobalFoods() {
    return _globalFoodRepository.watchTrashGlobalFoodList();
  }

  void updateAvailableFood(String id, String name, double calories, double weight) async {
    AppLogger.d("FoodManager: Updated food item '$name' to $calories kcal, $weight g (id: $id)");
    await _globalFoodRepository.updateToGlobalFoodList(id, name, calories, weight);
    onDataChanged?.call();
  }
}
