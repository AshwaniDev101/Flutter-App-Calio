import 'package:flutter/material.dart';

import '../../features/calorie_counter/models/food_stats.dart';
import '../config/app_settings.dart';

double getProgressRatio(FoodStats foodStats) {
  return (foodStats.calories / AppSettings.atLeastCalories).clamp(0, 1.0);
}

double getProgressRatioDetailed(FoodStats foodStats) {
  final calories = foodStats.calories;
  const minCalories = AppSettings.atLeastCalories;
  const maxCalories = AppSettings.atMaxCalories;

  if (calories <= minCalories) {
    return (calories / minCalories) * 0.5;
  } else if (calories <= maxCalories) {
    return 0.5 + ((calories - minCalories) / (maxCalories - minCalories)) * 0.5;
  } else {
    return 1.0;
  }
}

Color getProgressCircleColor(FoodStats foodStats) {
  final calories = foodStats.calories;
  const rangeA = AppSettings.atLeastCalories;
  const rangeB = AppSettings.atMaxCalories;

  if (calories < rangeA) {
    return Colors.amber;
  } else if (calories <= rangeB) {
    return Colors.green;
  } else {
    return Colors.red;
  }
}

Color getProgressColor(FoodStats foodStats) {
  return getProgressCircleColor(foodStats);
}

String trimTrailingZero(num value) {
  if (value % 1 == 0) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(1).replaceAll(RegExp(r'\.?0+$'), '');
}
