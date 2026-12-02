import 'package:flutter/material.dart';

import '../../../models/consumed_diet_food.dart';
import '../../../models/diet_food.dart';
import '../../../models/food_stats.dart';
import 'food_manager.dart';

enum SortType { aToB, bToA, calHighToLow, calLowToLHigh, consumed }

class CalorieCounterViewModel extends ChangeNotifier {
  DateTime pageDateTime;
  bool isOldPage = false;

  final FoodManager _foodManager = FoodManager.instance;

  String _searchQuery = '';
  SortType _sortType = SortType.aToB;

  CalorieCounterViewModel({
    required this.pageDateTime,
    required this.isOldPage,
  });

  String get searchQuery => _searchQuery;

  set updateSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  SortType get sortType => _sortType;

  set updateSortType(SortType value) {
    _sortType = value;
    notifyListeners();
  }

  void updatePageDateTime(DateTime dateTime) {
    pageDateTime = dateTime;
    notifyListeners();
  }

  Stream<List<DietFood>> get watchMergedFoodList =>
      _foodManager.watchMergedFoodList(pageDateTime);

  Stream<FoodStats?> get watchCurrentDayDashboardFoodStats =>
      _foodManager.watchCurrentDayDashboardFoodStats(pageDateTime);

  void addFood(DietFood food) {
    _foodManager.addToAvailableFood(food);
  }

  void editFood(DietFood food) {
    _foodManager.updateAvailableFood(food);
  }

  void deleteFood(DietFood food) {
    _foodManager.removeFromAvailableFood(food);
  }

  void onQuantityChange(double oldValue, double newValue, ConsumedDietFood consumedFood) {
    final deltaCount = newValue - oldValue;
    if (deltaCount != 0) {
      _foodManager.changeConsumedCount(deltaCount, consumedFood, pageDateTime);
    }
  }
}
