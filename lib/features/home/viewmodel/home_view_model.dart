import 'package:flutter/material.dart';

import '../models/food_stats.dart';
import 'food_manager.dart';

enum SortField {
  name('Name', Icons.sort_by_alpha_rounded),
  calories('Calories', Icons.local_fire_department_rounded),
  consumed('Logged Today', Icons.restaurant_rounded),
  calDensity('Calorie Density', Icons.bolt_rounded);

  final String label;
  final IconData icon;

  const SortField(this.label, this.icon);
}

enum SortType {
  aToB,
  bToA,
  calHighToLow,
  calLowToHigh,
  consumed,
  unconsumed,
  weightHighToLow,
  weightLowToHigh,
  calDensityHighToLow,
  calDensityLowToHigh,
}

class CalorieCounterViewModel extends ChangeNotifier {
  DateTime pageDateTime;
  bool isOldPage = false;

  final FoodManager _foodManager = FoodManager.instance;

  String _searchQuery = '';
  SortField _sortField = SortField.name;
  bool _isAscending = true;

  CalorieCounterViewModel({
    required this.pageDateTime,
    required this.isOldPage,
  });

  String get searchQuery => _searchQuery;

  set updateSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  SortField get sortField => _sortField;

  set updateSortField(SortField field) {
    if (_sortField == field) {
      // Re-tapping active field flips direction
      _isAscending = !_isAscending;
    } else {
      _sortField = field;
      // Default directions: Name -> Ascending (A-Z), others -> Descending (High-Low / Most Consumed)
      _isAscending = field == SortField.name;
    }
    notifyListeners();
  }

  bool get isAscending => _isAscending;

  set updateIsAscending(bool value) {
    _isAscending = value;
    notifyListeners();
  }

  void toggleSortDirection() {
    _isAscending = !_isAscending;
    notifyListeners();
  }

  // Backwards compatibility getter
  SortType get sortType {
    switch (_sortField) {
      case SortField.name:
        return _isAscending ? SortType.aToB : SortType.bToA;
      case SortField.calories:
        return _isAscending ? SortType.calLowToHigh : SortType.calHighToLow;
      case SortField.consumed:
        return _isAscending ? SortType.unconsumed : SortType.consumed;
      case SortField.calDensity:
        return _isAscending ? SortType.calDensityLowToHigh : SortType.calDensityHighToLow;
    }
  }

  set updateSortType(SortType value) {
    switch (value) {
      case SortType.aToB:
        _sortField = SortField.name;
        _isAscending = true;
        break;
      case SortType.bToA:
        _sortField = SortField.name;
        _isAscending = false;
        break;
      case SortType.calHighToLow:
        _sortField = SortField.calories;
        _isAscending = false;
        break;
      case SortType.calLowToHigh:
        _sortField = SortField.calories;
        _isAscending = true;
        break;
      case SortType.consumed:
        _sortField = SortField.consumed;
        _isAscending = false;
        break;
      case SortType.unconsumed:
        _sortField = SortField.consumed;
        _isAscending = true;
        break;
      case SortType.weightHighToLow:
      case SortType.weightLowToHigh:
      case SortType.calDensityHighToLow:
        _sortField = SortField.calDensity;
        _isAscending = false;
        break;
      case SortType.calDensityLowToHigh:
        _sortField = SortField.calDensity;
        _isAscending = true;
        break;
    }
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
