import 'dart:async';
import 'package:flutter/widgets.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../core/utils/logger.dart';
import '../../../database/drift/local_database.dart';
import '../../../database/repository/food_stats_history_repository.dart';
import '../../calorie_counter/models/food_stats.dart';
import '../models/week_stats.dart';

class CalorieHistoryViewModel extends ChangeNotifier {
  final DateTime pageDateTime;
  final FoodStatsHistoryRepository _repository = FoodStatsHistoryRepository.instance;

  StreamSubscription<List<DailyFoodStat>>? _subscription;
  bool _isDisposed = false;

  List<DailyFoodStat> yearStatsList = [];
  List<WeekStats> weeklyStatsList = [];
  Map<String, FoodStats> heatmap = {};

  CalorieHistoryViewModel({required this.pageDateTime}) {
    _listenToStats();
  }

  void _listenToStats() {
    _subscription?.cancel();
    _subscription = _repository
        .watchYearStats(year: pageDateTime.year)
        .distinct((prev, next) {
          if (prev.length != next.length) return false;
          for (int i = 0; i < prev.length; i++) {
            if (prev[i].dayId != next[i].dayId ||
                prev[i].totalCalories != next[i].totalCalories) {
              return false;
            }
          }
          return true;
        })
        .listen((allStatsList) {
      if (_isDisposed) return;

      yearStatsList = allStatsList;
      _buildDerivedStats(yearStatsList);
      notifyListeners();
    });
  }

  void _buildDerivedStats(List<DailyFoodStat> allStatsList) {
    final Map<String, FoodStats> newHeatmap = {};
    final List<WeekStats> newWeeklyStatsList = [];

    if (allStatsList.isNotEmpty) {
      final List<DailyFoodStat> sortedList = List.from(allStatsList);
      sortedList.sort((a, b) {
        final dateA = DateTimeHelper.fromDayMonthId(a.dayId, pageDateTime.year);
        final dateB = DateTimeHelper.fromDayMonthId(b.dayId, pageDateTime.year);
        return dateA.compareTo(dateB);
      });

      int? currentWeekNumber;
      FoodStats weeklyTotal = FoodStats.empty();

      for (final entry in sortedList) {
        final dateTimeFromId = DateTimeHelper.fromDayMonthId(entry.dayId, pageDateTime.year);
        final entryStats = FoodStats(calories: entry.totalCalories);

        newHeatmap[DateTimeHelper.toHeatmapKey(dateTimeFromId)] = entryStats;

        final entryWeek = WeekStats.getWeekInTheYear(dateTimeFromId);

        if (currentWeekNumber == entryWeek) {
          weeklyTotal = weeklyTotal.sum(entryStats);
        } else {
          if (currentWeekNumber != null) {
            newWeeklyStatsList.add(WeekStats(
              weekNumber: currentWeekNumber,
              year: pageDateTime.year,
              foodStats: weeklyTotal,
            ));
          }

          currentWeekNumber = entryWeek;
          weeklyTotal = entryStats;
        }
      }

      if (currentWeekNumber != null) {
        newWeeklyStatsList.add(WeekStats(
          weekNumber: currentWeekNumber,
          year: pageDateTime.year,
          foodStats: weeklyTotal,
        ));
      }
    }

    heatmap = newHeatmap;
    weeklyStatsList = newWeeklyStatsList;

    AppLogger.i("CalorieHistoryViewModel: Rebuilt derived stats - ${allStatsList.length} daily entries, ${newWeeklyStatsList.length} weekly aggregates, ${newHeatmap.length} heatmap days for year ${pageDateTime.year}");
  }

  Future<void> onDelete(DateTime cardDateTime) async {
    final dateStr = '${cardDateTime.year}-${cardDateTime.month.toString().padLeft(2, '0')}-${cardDateTime.day.toString().padLeft(2, '0')}';
    AppLogger.d("CalorieHistoryViewModel: Deleting history entry for $dateStr");
    await _repository.deleteFoodStats(date: cardDateTime);
  }

  String kcalToWeightString(double kcal) {
    const double kcalPerKg = 7700;
    final double totalKg = kcal / kcalPerKg;
    final int kg = totalKg.floor();
    final int g = ((totalKg - kg) * 1000).round();
    return '${kg}kg${g}g';
  }

  double sumFirstSevenCalories() {
    final int limit = yearStatsList.length < 7 ? yearStatsList.length : 7;
    double total = 0;
    for (int i = 0; i < limit; i++) {
      total += yearStatsList[i].totalCalories - 1700;
    }
    return total;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
