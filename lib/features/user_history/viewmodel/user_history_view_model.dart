import 'dart:async';
import 'package:flutter/widgets.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../database/repository/food_stats_history_repository.dart';
import '../../../models/food_stats.dart';
import '../../../models/food_stats_entry.dart';
import '../../../models/week_stats.dart';

class CalorieHistoryViewModel extends ChangeNotifier {
  final DateTime pageDateTime;
  final FoodStatsHistoryRepository _repository = FoodStatsHistoryRepository.instance;

  StreamSubscription<List<FoodStatsEntry>>? _subscription;
  bool _isDisposed = false;

  List<FoodStatsEntry> yearStatsList = [];
  List<WeekStats> weeklyStatsList = [];
  Map<String, FoodStats> heatmap = {};

  CalorieHistoryViewModel({required this.pageDateTime}) {
    _listenToStats();
  }

  void _listenToStats() {
    _subscription?.cancel();
    _subscription = _repository.watchYearStats(year: pageDateTime.year).listen((allStatsList) {
      if (_isDisposed) return;

      yearStatsList = allStatsList;
      _buildDerivedStats(yearStatsList);
      notifyListeners();
    });
  }

  void _buildDerivedStats(List<FoodStatsEntry> allStatsList) {
    final Map<String, FoodStats> newHeatmap = {};
    final List<WeekStats> newWeeklyStatsList = [];

    if (allStatsList.isNotEmpty) {
      final List<FoodStatsEntry> sortedList = List.from(allStatsList);
      sortedList.sort((a, b) {
        final dateA = DateTimeHelper.fromDayMonthId(a.id, pageDateTime.year);
        final dateB = DateTimeHelper.fromDayMonthId(b.id, pageDateTime.year);
        return dateA.compareTo(dateB);
      });

      int? currentWeekNumber;
      FoodStats weeklyTotal = FoodStats.empty();

      for (final entry in sortedList) {
        final dateTimeFromId = DateTimeHelper.fromDayMonthId(entry.id, pageDateTime.year);

        newHeatmap[DateTimeHelper.toHeatmapKey(dateTimeFromId)] = entry.foodStats;

        final entryWeek = WeekStats.getWeekInTheYear(dateTimeFromId);

        if (currentWeekNumber == entryWeek) {
          weeklyTotal = weeklyTotal.sum(entry.foodStats);
        } else {
          if (currentWeekNumber != null) {
            newWeeklyStatsList.add(WeekStats(
              weekNumber: currentWeekNumber,
              year: pageDateTime.year,
              foodStats: weeklyTotal,
            ));
          }

          currentWeekNumber = entryWeek;
          weeklyTotal = entry.foodStats;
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
  }

  Future<void> onDelete(DateTime cardDateTime) async {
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
      total += yearStatsList[i].foodStats.calories - 1700;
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
