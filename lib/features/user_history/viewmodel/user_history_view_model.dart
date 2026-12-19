import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/date_time_helper.dart';
import '../../../core/models/food_stats.dart';
import '../../../core/utils/logger.dart';
import '../../../database/repository/food_stats_history_repository.dart';
import '../models/month_stats.dart';
import '../models/week_stats.dart';

final calorieHistoryViewModelProvider =
    Provider.family<CalorieHistoryViewModel, int>((ref, year) {
  final vm = CalorieHistoryViewModel(
    pageDateTime: DateTime(year),
    repository: ref.watch(foodStatsHistoryRepositoryProvider),
  );
  ref.onDispose(vm.dispose);
  return vm;
});

class CalorieHistoryViewModel extends ChangeNotifier {
  final DateTime pageDateTime;
  final FoodStatsHistoryRepository _repository;

  StreamSubscription<List<DailyFoodStat>>? _subscription;
  bool _isDisposed = false;

  List<DailyFoodStat> yearStatsList = [];
  List<WeekStats> weeklyStatsList = [];
  List<MonthStats> monthlyStatsList = [];
  Map<String, FoodStats> heatmap = {};

  final Set<String> _expandedMonthKeys = {};

  CalorieHistoryViewModel({
    required this.pageDateTime,
    required FoodStatsHistoryRepository repository,
  }) : _repository = repository {
    _listenToStats();
  }

  bool isMonthExpanded(int year, int month) {
    final key = '$year-$month';
    return _expandedMonthKeys.contains(key);
  }

  void toggleMonthExpansion(int year, int month) {
    final key = '$year-$month';
    if (_expandedMonthKeys.contains(key)) {
      _expandedMonthKeys.remove(key);
    } else {
      _expandedMonthKeys.add(key);
    }
    notifyListeners();
  }

  void _listenToStats() {
    _subscription?.cancel();
    _subscription = _repository
        .watchYearStats(year: pageDateTime.year)
        .distinct((prev, next) {
          if (prev.length != next.length) return false;
          for (int i = 0; i < prev.length; i++) {
            if (prev[i].date != next[i].date ||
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
    final List<MonthStats> newMonthlyStatsList = [];

    if (allStatsList.isNotEmpty) {
      final List<DailyFoodStat> sortedList = List.from(allStatsList);
      sortedList.sort((a, b) => a.date.compareTo(b.date));

      int? currentWeekNumber;
      FoodStats weeklyTotal = FoodStats.empty();

      // Group daily stats by month: Key = 'year-month' -> List<DailyFoodStat>
      final Map<String, List<DailyFoodStat>> monthGroupMap = {};

      for (final entry in sortedList) {
        final dateTimeFromId = DateTimeHelper.fromIsoDateString(entry.date);
        final entryStats = FoodStats(calories: entry.totalCalories);

        // Map heatmap using ISO date key directly
        newHeatmap[entry.date] = entryStats;

        final monthKey = '${dateTimeFromId.year}-${dateTimeFromId.month}';
        monthGroupMap.putIfAbsent(monthKey, () => []).add(entry);

        final entryWeek = DateTimeHelper.getWeekInTheYear(dateTimeFromId);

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

      // Build MonthlyStats
      monthGroupMap.forEach((monthKey, dailyList) {
        final parts = monthKey.split('-');
        final year = int.parse(parts[0]);
        final month = int.parse(parts[1]);

        double monthCal = 0;
        for (final item in dailyList) {
          monthCal += item.totalCalories;
        }

        // Sub-weeks for this month
        final monthWeeks = newWeeklyStatsList.where((w) {
          return dailyList.any((d) {
            final dt = DateTimeHelper.fromIsoDateString(d.date);
            return DateTimeHelper.getWeekInTheYear(dt) == w.weekNumber;
          });
        }).toList();

        // Sort daily list descending for display
        final sortedDailyList = List<DailyFoodStat>.from(dailyList)
          ..sort((a, b) => b.date.compareTo(a.date));

        newMonthlyStatsList.add(MonthStats(
          year: year,
          month: month,
          foodStats: FoodStats(calories: monthCal),
          dailyStatsList: sortedDailyList,
          weeklyStatsList: monthWeeks,
        ));
      });

      // Sort monthly list descending (latest month first)
      newMonthlyStatsList.sort((a, b) {
        if (a.year != b.year) return b.year.compareTo(a.year);
        return b.month.compareTo(a.month);
      });

      // Expand the latest month by default if empty
      if (_expandedMonthKeys.isEmpty && newMonthlyStatsList.isNotEmpty) {
        final topMonth = newMonthlyStatsList.first;
        _expandedMonthKeys.add('${topMonth.year}-${topMonth.month}');
      }
    }

    heatmap = newHeatmap;
    weeklyStatsList = newWeeklyStatsList;
    monthlyStatsList = newMonthlyStatsList;

    AppLogger.t("CalorieHistoryViewModel: Rebuilt derived stats - ${allStatsList.length} daily entries, ${newWeeklyStatsList.length} weekly aggregates, ${newMonthlyStatsList.length} monthly aggregates, ${newHeatmap.length} heatmap days for year ${pageDateTime.year}");
  }

  Future<void> onDelete(DateTime cardDateTime) async {
    final dateStr = DateTimeHelper.toIsoDateString(cardDateTime);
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

  double sumFirstSevenCalories({double? targetCalories}) {
    final target = targetCalories ?? const CalorieConfig().idealCalories;
    final int limit = yearStatsList.length < 7 ? yearStatsList.length : 7;
    double total = 0;
    for (int i = 0; i < limit; i++) {
      total += yearStatsList[i].totalCalories - target;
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
