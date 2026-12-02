import 'dart:async';
import 'package:rxdart/rxdart.dart';

import '../../../core/helpers/date_time_helper.dart';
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

  final Map<String, Stream<List<DietFood>>> _mergedStreamCache = {};

  Stream<List<DietFood>> watchMergedFoodList(DateTime dateTime) {
    final cacheKey = DateTimeHelper.toDayMonthId(dateTime);
    if (_mergedStreamCache.containsKey(cacheKey)) {
      return _mergedStreamCache[cacheKey]!;
    }

    final dateStr = '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';

    final stream = Rx.combineLatest2<List<DietFood>, List<ConsumedDietFood>, List<DietFood>>(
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
            AppLogger.w("FoodManager: Consumed food item with id '$id' is missing from global food catalog. Marked as deleted.");
            return DietFood(
              id: consumed.id,
              name: 'Deleted',
              timestamp: consumed.timestamp,
              foodStats: consumed.foodStats,
              count: consumed.count,
            );
          }

          if (gFood != null && consumed != null) {
            if (gFood.foodStats.calories != consumed.foodStats.calories) {
              AppLogger.e("FoodManager: Calorie mismatch detected for '${gFood.name}' (id: $id). Global: ${gFood.foodStats.calories} kcal vs Consumed: ${consumed.foodStats.calories} kcal");
            }

            return gFood.copyWith(
              count: consumed.count,
              timestamp: consumed.timestamp,
            );
          }

          throw StateError("Invalid merge state for ID: $id");
        }).toList();

        mergedList.sort((a, b) => a.name.compareTo(b.name));

        AppLogger.i("FoodManager: Successfully merged ${globalDietFoodList.length} global foods with ${consumedDietFoodList.length} consumed items for $dateStr (Total: ${mergedList.length} items)");
        return mergedList;
      },
    )
    .distinct(_areFoodListsEqual)
    .shareReplay(maxSize: 1);

    _mergedStreamCache[cacheKey] = stream;
    return stream;
  }

  static bool _areFoodListsEqual(List<DietFood> a, List<DietFood> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].count != b[i].count ||
          a[i].foodStats.calories != b[i].foodStats.calories ||
          a[i].name != b[i].name) {
        return false;
      }
    }
    return true;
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
    AppLogger.d("FoodManager: Added new global food item '${food.name}' with ${food.foodStats.calories} kcal (id: ${food.id})");
    _dietFoodRepository.addToGlobalFoodList(food);
  }

  void changeConsumedCount(double deltaCount, ConsumedDietFood food, DateTime dateTime) {
    final dateStr = '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
    AppLogger.d("FoodManager: Changing consumed quantity for item id '${food.id}' by delta $deltaCount on $dateStr");
    _consumedDietFoodRepository.changeConsumedCount(deltaCount, food, dateTime);
  }

  void removeFromAvailableFood(DietFood food) {
    AppLogger.d("FoodManager: Removed food item '${food.name}' (id: ${food.id}) from global food catalog");
    _dietFoodRepository.deleteToGlobalFoodList(food.id);
  }

  void updateAvailableFood(DietFood food) {
    AppLogger.d("FoodManager: Updated food item '${food.name}' to ${food.foodStats.calories} kcal (id: ${food.id})");
    _dietFoodRepository.updateToGlobalFoodList(food.id, food);
  }

  void fixMissMatch(DietFood globalFoodItem, ConsumedDietFood consumedFoodItem, DateTime dateTime) {
    final dateStr = '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
    AppLogger.w("FoodManager: Resolving nutrition mismatch for '${globalFoodItem.name}' (id: ${globalFoodItem.id}) on $dateStr");
    final oldConsumedFoodItem = consumedFoodItem;
    final newConsumedFoodItem = ConsumedDietFood.fromDietFood(globalFoodItem);
    _consumedDietFoodRepository.updateConsumedFood(newConsumedFoodItem, oldConsumedFoodItem, dateTime);
  }
}
