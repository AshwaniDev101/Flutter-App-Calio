import 'package:flutter/material.dart';

import '../models/food_stats.dart';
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

  Stream<List<FoodItemDisplay>> get watchMergedFoodList =>
      _foodManager.watchMergedFoodList(pageDateTime);

  Stream<FoodStats?> get watchCurrentDayDashboardFoodStats =>
      _foodManager.watchCurrentDayDashboardFoodStats(pageDateTime);

  void addFood(String uuid, String name, double calories, double weight) {
    _foodManager.addToAvailableFood(uuid, name, calories, weight);
  }

  void editFood(String id, String name, double calories, double weight) {
    _foodManager.updateAvailableFood(id, name, calories, weight);
  }

  void deleteFood(String id) {
    _foodManager.removeFromAvailableFood(id);
  }

  void onQuantityChange(double oldValue, double newValue, FoodItemDisplay item) {
    final deltaCount = newValue - oldValue;
    if (deltaCount != 0) {
      _foodManager.changeConsumedCount(deltaCount, item, pageDateTime);
    }
  }
}
