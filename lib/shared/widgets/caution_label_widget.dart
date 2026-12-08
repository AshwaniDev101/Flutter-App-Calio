import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/calorie_config.dart';
import '../../features/home/models/food_stats.dart';

class CationLabelWidget extends ConsumerWidget {
  final FoodStats foodStats;

  const CationLabelWidget({
    super.key,
    required this.foodStats,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(calorieConfigProvider);

    if (config.isExceeded(foodStats.calories)) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
        decoration: BoxDecoration(
          color: config.color3,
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
