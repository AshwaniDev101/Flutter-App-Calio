import '../../calorie_counter/models/food_stats.dart';

class WeekStats {
  final int weekNumber;
  final int year;
  final FoodStats foodStats;

  WeekStats({
    required this.weekNumber,
    required this.year,
    required this.foodStats,
  });

  static int getWeekInTheYear(DateTime date) {
    int dayOfYear = int.parse(
        '${date.difference(DateTime(date.year, 1, 1)).inDays + 1}');
    return ((dayOfYear - date.weekday + 10) / 7).floor();
  }
}
