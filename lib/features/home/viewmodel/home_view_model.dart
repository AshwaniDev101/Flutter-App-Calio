import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/date_time_helper.dart';
import '../../../core/models/food_stats.dart';
import '../../../database/shared_preference/food_input_preferences.dart';
import '../../../database/shared_preference/sort_preferences.dart';
import 'food_manager.dart';

typedef HomeViewKey = ({String dateKey, bool isOldPage});

final calorieCounterViewModelProvider =
    Provider.autoDispose.family<CalorieCounterViewModel, HomeViewKey>((ref, key) {
  final vm = CalorieCounterViewModel(
    pageDateTime: DateTimeHelper.fromIsoDateString(key.dateKey),
    isOldPage: key.isOldPage,
    foodManager: ref.watch(foodManagerProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
  ref.onDispose(vm.dispose);
  return vm;
});

enum SortField {
  name('by name', Icons.sort_by_alpha_rounded),
  calories('by calories', Icons.local_fire_department_rounded),
  consumed('by logged today', Icons.restaurant_rounded),
  calDensity('by calorie density', Icons.bolt_rounded);

  final String label;
  final IconData icon;

  const SortField(this.label, this.icon);
}

enum SortOption {
  nameAsc('by name (A–Z)', SortField.name, true),
  nameDesc('by name (Z–A)', SortField.name, false),
  calAsc('by calories (Low to High)', SortField.calories, true),
  calDesc('by calories (High to Low)', SortField.calories, false),
  consumedAsc('by logged today (Least to Most)', SortField.consumed, true),
  consumedDesc('by logged today (Most to Least)', SortField.consumed, false),
  calDensityAsc('by calorie density (Low to High)', SortField.calDensity, true),
  calDensityDesc('by calorie density (High to Low)', SortField.calDensity, false);

  final String label;
  final SortField field;
  final bool isAscending;

  const SortOption(this.label, this.field, this.isAscending);

  static SortOption fromFieldAndDirection(SortField field, bool isAscending) {
    return SortOption.values.firstWhere(
      (o) => o.field == field && o.isAscending == isAscending,
      orElse: () => SortOption.nameAsc,
    );
  }
}

class CalorieCounterViewModel extends ChangeNotifier {
  DateTime pageDateTime;
  bool isOldPage = false;

  final FoodManager? _foodManager;
  final SharedPreferences? _prefs;

  String _searchQuery = '';
  SortField _sortField = SortField.name;
  bool _isAscending = true;

  // Memoization cache for getFilteredAndSortedFoods
  List<FoodItemDisplay>? _lastInputFoods;
  String? _lastQuery;
  SortField? _lastSortField;
  bool? _lastIsAscending;
  List<FoodItemDisplay>? _cachedFilteredFoods;

  final Map<SortField, bool> _fieldDirections = {
    SortField.name: true,
    SortField.calories: false,
    SortField.consumed: false,
    SortField.calDensity: false,
  };

  late Stream<List<FoodItemDisplay>> _mergedFoodListStream;
  late Stream<FoodStats?> _dashboardFoodStatsStream;

  CalorieCounterViewModel({
    required this.pageDateTime,
    required this.isOldPage,
    FoodManager? foodManager,
    SharedPreferences? prefs,
  })  : _foodManager = foodManager,
        _prefs = prefs {
    _initStreams();
    _loadPersistedSortOptions();
  }

  void _initStreams() {
    final foodManager = _foodManager;
    if (foodManager == null) {
      _mergedFoodListStream = const Stream.empty();
      _dashboardFoodStatsStream = const Stream.empty();
      return;
    }

    _mergedFoodListStream = Stream.multi((controller) {
      final sub = foodManager.watchMergedFoodList(pageDateTime).listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = () => sub.cancel();
    });

    _dashboardFoodStatsStream = Stream.multi((controller) {
      final sub = foodManager.watchCurrentDayDashboardFoodStats(pageDateTime).listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = () => sub.cancel();
    });
  }

  Future<void> _loadPersistedSortOptions() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final sortPrefs = SortPreferences(prefs);

    for (final field in SortField.values) {
      final savedDir = sortPrefs.getFieldDirection(field.name);
      if (savedDir != null) {
        _fieldDirections[field] = savedDir;
      }
    }

    final activeOptionName = sortPrefs.activeSortOptionName;
    if (activeOptionName != null) {
      final matched = SortOption.values.firstWhere(
        (o) => o.name == activeOptionName,
        orElse: () => SortOption.nameAsc,
      );
      _sortField = matched.field;
      _isAscending = matched.isAscending;
      _fieldDirections[matched.field] = matched.isAscending;
      notifyListeners();
    }
  }

  Future<void> _persistSortOptions() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final sortPrefs = SortPreferences(prefs);
    await sortPrefs.setActiveSortOptionName(sortOption.name);
    await sortPrefs.setFieldDirection(_sortField.name, _isAscending);
  }

  String get searchQuery => _searchQuery;

  set updateSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  SortField get sortField => _sortField;

  SortOption get sortOption => SortOption.fromFieldAndDirection(_sortField, _isAscending);

  String get activeSortText => 'Sort ${_sortField.label}';

  set updateSortOption(SortOption option) {
    _sortField = option.field;
    _isAscending = option.isAscending;
    _fieldDirections[option.field] = option.isAscending;
    _persistSortOptions();
    notifyListeners();
  }

  set updateSortField(SortField field) {
    if (_sortField == field) {
      // Re-tapping active field flips direction
      _isAscending = !_isAscending;
    } else {
      _sortField = field;
      _isAscending = _fieldDirections[field] ?? (field == SortField.name);
    }
    _fieldDirections[field] = _isAscending;
    _persistSortOptions();
    notifyListeners();
  }

  bool get isAscending => _isAscending;

  set updateIsAscending(bool value) {
    _isAscending = value;
    _fieldDirections[_sortField] = value;
    _persistSortOptions();
    notifyListeners();
  }

  void toggleSortDirection() {
    _isAscending = !_isAscending;
    _fieldDirections[_sortField] = _isAscending;
    _persistSortOptions();
    notifyListeners();
  }

  void updatePageDateTime(DateTime dateTime) {
    if (pageDateTime != dateTime) {
      pageDateTime = dateTime;
      _initStreams();
      notifyListeners();
    }
  }

  Stream<List<FoodItemDisplay>> get watchMergedFoodList => _mergedFoodListStream;

  Stream<FoodStats?> get watchCurrentDayDashboardFoodStats => _dashboardFoodStatsStream;

  List<FoodItemDisplay> getFilteredAndSortedFoods(List<FoodItemDisplay> foods) {
    final query = _searchQuery.toLowerCase().trim();

    if (_cachedFilteredFoods != null &&
        identical(foods, _lastInputFoods) &&
        query == _lastQuery &&
        _sortField == _lastSortField &&
        _isAscending == _lastIsAscending) {
      return _cachedFilteredFoods!;
    }

    final filtered = foods.where((f) {
      if (query.isEmpty) return true;
      return f.name.toLowerCase().contains(query) ||
          f.description.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      final cmp = switch (_sortField) {
        SortField.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        SortField.calories => a.calories.compareTo(b.calories),
        SortField.consumed => a.count.compareTo(b.count),
        SortField.calDensity => _compareByCalorieDensity(a, b),
      };
      return _isAscending ? cmp : -cmp;
    });

    _lastInputFoods = foods;
    _lastQuery = query;
    _lastSortField = _sortField;
    _lastIsAscending = _isAscending;
    _cachedFilteredFoods = filtered;

    return filtered;
  }

  static int _compareByCalorieDensity(FoodItemDisplay a, FoodItemDisplay b) {
    final aDensityBase = FoodInputPreferences.normalizedQuantityForDensity(
      a.measurementValue,
      a.measurementType,
    );
    final bDensityBase = FoodInputPreferences.normalizedQuantityForDensity(
      b.measurementValue,
      b.measurementType,
    );
    return (aDensityBase > 0 ? a.calories / aDensityBase : 0)
        .compareTo(bDensityBase > 0 ? b.calories / bDensityBase : 0);
  }

  bool get isToday => DateTimeHelper.isSameDate(pageDateTime, DateTime.now());

  bool canDeleteItem(FoodItemDisplay item) => isToday || item.isLoggedOnDay;

  FoodManager get _requireFoodManager {
    final fm = _foodManager;
    if (fm == null) {
      throw StateError('CalorieCounterViewModel was constructed without a FoodManager.');
    }
    return fm;
  }

  Future<void> addFood(
    String uuid,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency, {
    String description = '',
  }) {
    return _requireFoodManager.addFoodForDate(
      pageDateTime,
      uuid,
      name,
      calories,
      measurementValue,
      measurementType,
      price,
      currency,
      description: description,
    );
  }

  Future<void> editFood(
    FoodItemDisplay existingItem,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency, {
    String description = '',
  }) {
    return _requireFoodManager.updateFoodForDate(
      pageDateTime,
      existingItem,
      name,
      calories,
      measurementValue,
      measurementType,
      price,
      currency,
      description: description,
    );
  }

  Future<void> deleteFood(FoodItemDisplay item) {
    return _requireFoodManager.deleteFoodForDate(pageDateTime, item);
  }

  Future<void> onQuantityChange(double oldValue, double newValue, FoodItemDisplay item) async {
    final deltaCount = newValue - oldValue;
    if (deltaCount != 0) {
      await _requireFoodManager.changeConsumedCount(deltaCount, item, pageDateTime);
    }
  }
}
