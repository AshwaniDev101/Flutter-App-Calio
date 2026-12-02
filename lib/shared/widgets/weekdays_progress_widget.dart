import 'package:flutter/material.dart';
import '../../features/calorie_counter/models/food_stats.dart';

class WeekdaysProgressWidget extends StatelessWidget {
  final Map<int, FoodStats> weekStatsMap;
  final double targetCalories;

  const WeekdaysProgressWidget({
    super.key,
    required this.weekStatsMap,
    this.targetCalories = 2000.0,
  });

  @override
  Widget build(BuildContext context) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(7, (index) {
        final dayIndex = index + 1;
        final foodStats = weekStatsMap[dayIndex] ?? FoodStats.empty();
        final isGoalReached = foodStats.calories >= targetCalories;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              days[index],
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Icon(
              isGoalReached ? Icons.check_circle : Icons.circle_outlined,
              size: 16,
              color: isGoalReached ? Colors.green : Colors.grey,
            ),
          ],
        );
      }),
    );
  }
}
