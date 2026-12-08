import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/calorie_config.dart';

class CaloriePreferences {
  static const String _keyMinimumGoalCalories = 'minimum_goal_calories';
  static const String _keyMaximumGoalCalories = 'maximum_goal_calories';
  static const String _keyExceededCalories = 'exceeded_calories';
  static const String _keyMaxCalories = 'max_calories';
  static const String _keyPendingReplaceAllGoalHistory =
      'pending_replace_all_goal_history';

  final SharedPreferences _prefs;

  CaloriePreferences(this._prefs);

  double? get minimumGoalCalories => _prefs.getDouble(_keyMinimumGoalCalories);
  double? get maximumGoalCalories => _prefs.getDouble(_keyMaximumGoalCalories);
  double? get exceededCalories => _prefs.getDouble(_keyExceededCalories);
  double? get maxCalories => _prefs.getDouble(_keyMaxCalories);
  bool get pendingReplaceAllGoalHistory =>
      _prefs.getBool(_keyPendingReplaceAllGoalHistory) ?? false;

  CalorieConfig loadInto(CalorieConfig base) {
    final t1 = minimumGoalCalories ?? base.tick1;
    final t2 = maximumGoalCalories ?? base.tick2;
    final t3 = exceededCalories ?? base.tick3;
    final maxCal = maxCalories ?? base.maxCalories;

    if (t1 <= 0 || t1 >= t2 || t2 >= t3 || t3 >= maxCal) {
      return base;
    }

    return base.copyWith(
      tick1: t1,
      tick2: t2,
      tick3: t3,
      maxCalories: maxCal,
    );
  }

  Future<bool> setTargets({
    required double minimumGoalCalories,
    required double maximumGoalCalories,
    required double exceededCalories,
    required double maxCalories,
  }) async {
    final r1 = await _prefs.setDouble(_keyMinimumGoalCalories, minimumGoalCalories);
    final r2 = await _prefs.setDouble(_keyMaximumGoalCalories, maximumGoalCalories);
    final r3 = await _prefs.setDouble(_keyExceededCalories, exceededCalories);
    final r4 = await _prefs.setDouble(_keyMaxCalories, maxCalories);
    return r1 && r2 && r3 && r4;
  }

  Future<bool> setPendingReplaceAllGoalHistory(bool value) async {
    if (!value) {
      return _prefs.remove(_keyPendingReplaceAllGoalHistory);
    }
    return _prefs.setBool(_keyPendingReplaceAllGoalHistory, true);
  }

  Future<bool> clearTargets() async {
    final r1 = await _prefs.remove(_keyMinimumGoalCalories);
    final r2 = await _prefs.remove(_keyMaximumGoalCalories);
    final r3 = await _prefs.remove(_keyExceededCalories);
    final r4 = await _prefs.remove(_keyMaxCalories);
    return r1 && r2 && r3 && r4;
  }
}
