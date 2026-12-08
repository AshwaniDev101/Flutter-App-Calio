import 'package:flutter/material.dart';

import '../../features/home/models/food_stats.dart';
import '../config/calorie_config.dart';

double getProgressRatio(
  FoodStats foodStats, {
  CalorieConfig config = const CalorieConfig(),
}) {
  return config.progressRatio(foodStats.calories);
}

double getProgressRatioDetailed(
  FoodStats foodStats, {
  CalorieConfig config = const CalorieConfig(),
}) {
  final calories = foodStats.calories;
  final minCalories = config.minCalories;
  final maxCalories = config.maxTargetCalories;

  if (calories <= minCalories) {
    return minCalories > 0 ? (calories / minCalories) * 0.5 : 0.0;
  } else if (calories <= maxCalories) {
    final range = maxCalories - minCalories;
    return range > 0 ? 0.5 + ((calories - minCalories) / range) * 0.5 : 1.0;
  } else {
    return 1.0;
  }
}

Color getProgressCircleColor(
  FoodStats foodStats, {
  CalorieConfig config = const CalorieConfig(),
}) {
  return config.colorForValue(foodStats.calories);
}

Color getProgressColor(
  FoodStats foodStats, {
  CalorieConfig config = const CalorieConfig(),
}) {
  return getProgressCircleColor(foodStats, config: config);
}

String trimTrailingZero(num value) {
  if (value % 1 == 0) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(1).replaceAll(RegExp(r'\.?0+$'), '');
}
