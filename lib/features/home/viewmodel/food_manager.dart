import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../core/utils/logger.dart';
import '../../../database/drift/local_database.dart';
import '../../../database/repository/consumed_diet_food_repository.dart';
import '../../../database/repository/food_stats_history_repository.dart';
import '../../../database/repository/global_diet_food_repository.dart';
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

  final _dietFoodRepository = GlobalDietFoodRepository.instance;
  final _foodStatsHistoryRepository = FoodStatsHistoryRepository.instance;
  final _consumedDietFoodRepository = ConsumedDietFoodRepository.instance;

  final Map<String, Stream<List<FoodItemDisplay>>> _mergedStreamCache = {};

  VoidCallback? onDataChanged;

  void clearCache() {
    _mergedStreamCache.clear();
  }

  Stream<List<FoodItemDisplay>> watchMergedFoodList(DateTime dateTime) {
    final cacheKey = DateTimeHelper.toIsoDateString(dateTime);
    if (_mergedStreamCache.containsKey(cacheKey)) {
      return _mergedStreamCache[cacheKey]!;
    }

    final dateStr = DateTimeHelper.toIsoDateString(dateTime);

    final stream = Rx.combineLatest2<List<GlobalDietFood>, List<ConsumedDietFood>, List<FoodItemDisplay>>(
      _watchGlobalDietFood(),
      _watchConsumedFood(dateTime),
      (globalDietFoodList, consumedDietFoodList) {
        final Map<String, GlobalDietFood> globalMap = {
          for (final g in globalDietFoodList) g.uuid: g
        };
        final Map<String, ConsumedDietFood> consumedMap = {
          for (final c in consumedDietFoodList) (c.globalFoodId ?? c.uuid): c
        };

        final Set<String> allIds = {
          ...globalMap.keys,
          ...consumedMap.keys,
        };

        final List<FoodItemDisplay> mergedList = allIds.map((id) {
          final gFood = globalMap[id];
          final consumed = consumedMap[id];

          if (gFood != null && consumed == null) {
            return FoodItemDisplay(
              id: gFood.uuid,
              name: gFood.name,
              calories: gFood.calories,
              weight: gFood.weight,
              count: 0.0,
            );
          }

          if (gFood == null && consumed != null) {
            return FoodItemDisplay(
              id: consumed.globalFoodId ?? consumed.uuid,
              name: consumed.name,
              calories: consumed.calories,
              weight: consumed.weight,
              count: consumed.quantity,
            );
          }

          if (gFood != null && consumed != null) {
            return FoodItemDisplay(
              id: gFood.uuid,
              name: gFood.name,
              calories: gFood.calories,
              weight: gFood.weight,
              count: consumed.quantity,
            );
          }

          throw StateError("Invalid merge state for ID: $id");
        }).toList();

        mergedList.sort((a, b) => a.name.compareTo(b.name));

        AppLogger.i("FoodManager: Merged ${globalDietFoodList.length} global foods with ${consumedDietFoodList.length} consumed items for $dateStr (${mergedList.length} items)");
        return mergedList;
      },
    )
    .distinct(_areFoodListsEqual)
    .shareReplay(maxSize: 1);

    _mergedStreamCache[cacheKey] = stream;
    return stream;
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

  Stream<List<GlobalDietFood>> _watchGlobalDietFood() {
    return _dietFoodRepository.watchGlobalFoodList();
  }

  Stream<List<ConsumedDietFood>> _watchConsumedFood(DateTime dateTime) {
    return _consumedDietFoodRepository.watchConsumedFood(dateTime);
  }

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime dateTime) {
    return _foodStatsHistoryRepository.watchCurrentDayDashboardFoodStats(dateTime);
  }

  void addToAvailableFood(String uuid, String name, double calories, double weight) async {
    AppLogger.d("FoodManager: Added new global food item '$name' ($weight g) with $calories kcal (id: $uuid)");
    await _dietFoodRepository.addToGlobalFoodList(uuid, name, calories, weight);
    onDataChanged?.call();
  }

  void changeConsumedCount(double deltaCount, FoodItemDisplay item, DateTime dateTime) async {
    final dateStr = DateTimeHelper.toIsoDateString(dateTime);
    AppLogger.d("FoodManager: Changing consumed quantity for item id '${item.id}' by delta $deltaCount on $dateStr");
    await _consumedDietFoodRepository.changeConsumedCount(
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
    AppLogger.d("FoodManager: Removed food item (id: $id) from global food catalog");
    await _dietFoodRepository.deleteToGlobalFoodList(id);
    onDataChanged?.call();
  }

  void updateAvailableFood(String id, String name, double calories, double weight) async {
    AppLogger.d("FoodManager: Updated food item '$name' to $calories kcal, $weight g (id: $id)");
    await _dietFoodRepository.updateToGlobalFoodList(id, name, calories, weight);
    onDataChanged?.call();
  }
}
