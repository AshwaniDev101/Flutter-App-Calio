import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/calorie_config.dart';

class CalorieCalculatorSettings {
  final bool isMale;
  final double weightKg;
  final double heightCm;
  final double ageYears;
  final int activityIndex;
  final double deficitKcal;
  final bool useRecommendedThresholds;
  final double? sampleIntakeKcal;

  const CalorieCalculatorSettings({
    this.isMale = true,
    this.weightKg = 100.0,
    this.heightCm = 180.0,
    this.ageYears = 29.0,
    this.activityIndex = 0,
    this.deficitKcal = 500.0,
    this.useRecommendedThresholds = true,
    this.sampleIntakeKcal,
  });
}

class CaloriePreferences {
  static const String _keyMinimumGoalCalories = 'minimum_goal_calories';
  static const String _keyMaximumGoalCalories = 'maximum_goal_calories';
  static const String _keyExceededCalories = 'exceeded_calories';
  static const String _keyMaxCalories = 'max_calories';
  static const String _keyRelativeTickSpacing = 'relative_tick_spacing';
  static const String _keyPendingReplaceAllGoalHistory =
      'pending_replace_all_goal_history';

  static const String _keyCalcIsMale = 'calc_is_male';
  static const String _keyCalcWeightKg = 'calc_weight_kg';
  static const String _keyCalcHeightCm = 'calc_height_cm';
  static const String _keyCalcAgeYears = 'calc_age_years';
  static const String _keyCalcActivityIdx = 'calc_activity_idx';
  static const String _keyCalcDeficitKcal = 'calc_deficit_kcal';
  static const String _keyCalcUseRecommended = 'calc_use_recommended';
  static const String _keyCalcSampleIntakeKcal = 'calc_sample_intake_kcal';

  final SharedPreferences _prefs;

  CaloriePreferences(this._prefs);

  double? get minimumGoalCalories => _prefs.getDouble(_keyMinimumGoalCalories);
  double? get maximumGoalCalories => _prefs.getDouble(_keyMaximumGoalCalories);
  double? get exceededCalories => _prefs.getDouble(_keyExceededCalories);
  double? get maxCalories => _prefs.getDouble(_keyMaxCalories);
  bool get relativeTickSpacing =>
      _prefs.getBool(_keyRelativeTickSpacing) ?? true;
  bool get pendingReplaceAllGoalHistory =>
      _prefs.getBool(_keyPendingReplaceAllGoalHistory) ?? false;

  bool get hasLegacyCalculatorOrSpacingKeys =>
      _prefs.containsKey(_keyCalcIsMale) ||
      _prefs.containsKey(_keyCalcWeightKg) ||
      _prefs.containsKey(_keyCalcHeightCm) ||
      _prefs.containsKey(_keyCalcAgeYears) ||
      _prefs.containsKey(_keyCalcActivityIdx) ||
      _prefs.containsKey(_keyCalcDeficitKcal) ||
      _prefs.containsKey(_keyCalcUseRecommended) ||
      _prefs.containsKey(_keyRelativeTickSpacing);

  CalorieCalculatorSettings loadCalculatorSettings({
    int maxActivityIndex = 4,
  }) {
    const defaults = CalorieCalculatorSettings();
    return CalorieCalculatorSettings(
      isMale: _prefs.getBool(_keyCalcIsMale) ?? defaults.isMale,
      weightKg:
          (_prefs.getDouble(_keyCalcWeightKg) ?? defaults.weightKg).clamp(25.0, 250.0),
      heightCm:
          (_prefs.getDouble(_keyCalcHeightCm) ?? defaults.heightCm).clamp(100.0, 250.0),
      ageYears:
          (_prefs.getDouble(_keyCalcAgeYears) ?? defaults.ageYears).clamp(10.0, 110.0),
      activityIndex:
          (_prefs.getInt(_keyCalcActivityIdx) ?? defaults.activityIndex)
              .clamp(0, maxActivityIndex),
      deficitKcal:
          (_prefs.getDouble(_keyCalcDeficitKcal) ?? defaults.deficitKcal)
              .clamp(-1000.0, 1500.0),
      useRecommendedThresholds:
          _prefs.getBool(_keyCalcUseRecommended) ??
              defaults.useRecommendedThresholds,
      sampleIntakeKcal: _prefs.getDouble(_keyCalcSampleIntakeKcal),
    );
  }

  Future<bool> saveCalculatorSettings(CalorieCalculatorSettings settings) async {
    final futures = <Future<bool>>[
      _prefs.setBool(_keyCalcIsMale, settings.isMale),
      _prefs.setDouble(_keyCalcWeightKg, settings.weightKg),
      _prefs.setDouble(_keyCalcHeightCm, settings.heightCm),
      _prefs.setDouble(_keyCalcAgeYears, settings.ageYears),
      _prefs.setInt(_keyCalcActivityIdx, settings.activityIndex),
      _prefs.setDouble(_keyCalcDeficitKcal, settings.deficitKcal),
      _prefs.setBool(
        _keyCalcUseRecommended,
        settings.useRecommendedThresholds,
      ),
      if (settings.sampleIntakeKcal != null)
        _prefs.setDouble(_keyCalcSampleIntakeKcal, settings.sampleIntakeKcal!),
    ];
    final results = await Future.wait(futures);
    return results.every((ok) => ok);
  }

  CalorieConfig loadInto(CalorieConfig base) {
    final t1 = minimumGoalCalories ?? base.tick1;
    final t2 = maximumGoalCalories ?? base.tick2;
    final t3 = exceededCalories ?? base.tick3;
    final maxCal = maxCalories ?? base.maxCalories;
    final useRelative = relativeTickSpacing;

    if (t1 <= 0 || t1 >= t2 || t2 >= t3 || t3 >= maxCal) {
      return base.copyWith(useRelativeTickSpacing: useRelative);
    }

    return base.copyWith(
      tick1: t1,
      tick2: t2,
      tick3: t3,
      maxCalories: maxCal,
      useRelativeTickSpacing: useRelative,
    );
  }

  Future<bool> setRelativeTickSpacing(bool value) async {
    return _prefs.setBool(_keyRelativeTickSpacing, value);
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
