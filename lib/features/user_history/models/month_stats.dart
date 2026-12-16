import 'package:intl/intl.dart';

import '../../../core/models/food_stats.dart';
import 'week_stats.dart';

class MonthStats {
  final int year;
  final int month;
  final FoodStats foodStats;
  final List<DailyFoodStat> dailyStatsList;
  final List<WeekStats> weeklyStatsList;

  MonthStats({
    required this.year,
    required this.month,
    required this.foodStats,
    required this.dailyStatsList,
    required this.weeklyStatsList,
  });

  String get monthName => DateFormat('MMMM yyyy').format(DateTime(year, month, 1));
  String get shortMonthName => DateFormat('MMM yyyy').format(DateTime(year, month, 1));

  int get daysTracked => dailyStatsList.length;
  int get daysInMonth => DateTime(year, month + 1, 0).day;
  double get dailyAverage => daysTracked > 0 ? foodStats.calories / daysTracked : 0.0;
}
