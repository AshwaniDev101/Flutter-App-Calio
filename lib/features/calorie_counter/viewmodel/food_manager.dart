import 'dart:async';
import 'package:rxdart/rxdart.dart';

import '../../../core/utils/logger.dart';
import '../../../database/repository/consumed_diet_food_repository.dart';
import '../../../database/repository/food_stats_history_repository.dart';
import '../../../database/repository/global_diet_food_repository.dart';
import '../../../models/consumed_diet_food.dart';
import '../../../models/diet_food.dart';
import '../../../models/food_stats.dart';

class FoodManager {
  FoodManager._internal();

  static final FoodManager _instance = FoodManager._internal();

  static FoodManager get instance => _instance;

  final _dietFoodRepository = GlobalDietFoodRepository.instance;
  final _foodStatsHistoryRepository = FoodStatsHistoryRepository.instance;
  final _consumedDietFoodRepository = ConsumedDietFoodRepository.instance;

  Stream<List<DietFood>> watchMergedFoodList(DateTime dateTime) {
    return Rx.combineLatest2<List<DietFood>, List<ConsumedDietFood>, List<DietFood>>(
      _watchGlobalDietFood(),
      _watchConsumedFood(dateTime),
      (globalDietFoodList, consumedDietFoodList) {
        final Map<String, DietFood> globalMap = {
          for (final g in globalDietFoodList) g.id: g
        };
        final Map<String, ConsumedDietFood> consumedMap = {
          for (final c in consumedDietFoodList) c.id: c
        };

        final Set<String> allIds = {
          ...globalMap.keys,
          ...consumedMap.keys,
        };

        final List<DietFood> mergedList = allIds.map((id) {
          final gFood = globalMap[id];
          final consumed = consumedMap[id];

          if (gFood != null && consumed == null) return gFood;

          if (gFood == null && consumed != null) {
            Log.w("⚠️ Consumed item missing globally: $id");
            return DietFood(id: consumed.id, name: 'Deleted', timestamp: consumed.timestamp, foodStats: consumed.foodStats, count: consumed.count);
          }

          if (gFood != null && consumed != null) {
            if (gFood.foodStats.calories != consumed.foodStats.calories) {
              Log.e("❗ Mismatch for ${gFood.name} (ID: $id)");
            }

            return gFood.copyWith(
              count: consumed.count,
              timestamp: consumed.timestamp,
            );
          }

          throw StateError("Invalid merge state for ID: $id");
        }).toList();

        mergedList.sort((a, b) => a.name.compareTo(b.name));

        Log.i("---- ✅ Merge Complete G|C[${globalDietFoodList.length}|${consumedDietFoodList.length}] ----");
        return mergedList;
      },
    );
  }

  Stream<List<DietFood>> _watchGlobalDietFood() {
    return _dietFoodRepository.watchGlobalFoodList();
  }

  Stream<List<ConsumedDietFood>> _watchConsumedFood(DateTime dateTime) {
    return _consumedDietFoodRepository.watchConsumedFood(dateTime);
  }

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime dateTime) {
    return _foodStatsHistoryRepository.watchCurrentDayDashboardFoodStats(dateTime);
  }

  void addToAvailableFood(DietFood food) {
    _dietFoodRepository.addToGlobalFoodList(food);
  }

  void changeConsumedCount(double count, ConsumedDietFood food, DateTime dateTime) {
    _consumedDietFoodRepository.changeConsumedCount(count, food, dateTime);
  }

  void removeFromAvailableFood(DietFood food) {
    _dietFoodRepository.deleteToGlobalFoodList(food.id);
  }

  void updateAvailableFood(DietFood food) {
    _dietFoodRepository.updateToGlobalFoodList(food.id, food);
  }

  void fixMissMatch(DietFood globalFoodItem, ConsumedDietFood consumedFoodItem, DateTime dateTime) {
    final oldConsumedFoodItem = consumedFoodItem;
    final newConsumedFoodItem = ConsumedDietFood.fromDietFood(globalFoodItem);
    _consumedDietFoodRepository.updateConsumedFood(newConsumedFoodItem, oldConsumedFoodItem, dateTime);
  }
}
