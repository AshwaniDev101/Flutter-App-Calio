import 'package:flutter/material.dart';
import '../../core/config/app_settings.dart';
import '../../features/calorie_counter/models/food_stats.dart';

class CationLabelWidget extends StatelessWidget {
  final FoodStats foodStats;

  const CationLabelWidget({
    super.key,
    required this.foodStats,
  });

  @override
  Widget build(BuildContext context) {
    final double maxCalories = AppSettings.atMaxCalories.toDouble();

    final isExceeded = foodStats.calories > maxCalories;

    if (isExceeded) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Center(
          child: Text(
            'RISK',
            style: TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
    return const SizedBox();
  }
}
