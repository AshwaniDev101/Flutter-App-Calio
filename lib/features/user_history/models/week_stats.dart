import '../../home/models/food_stats.dart';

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

  static List<DateTime> datesForWeek(int year, int weekNumber) {
    final jan4 = DateTime(year, 1, 4);
    final week1Monday = jan4.subtract(Duration(days: jan4.weekday - 1));
    final weekStart = week1Monday.add(Duration(days: (weekNumber - 1) * 7));
    return List<DateTime>.generate(
      7,
      (index) => weekStart.add(Duration(days: index)),
    );
  }
}
