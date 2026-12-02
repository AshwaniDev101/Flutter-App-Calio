import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/helpers/date_time_helper.dart';
import '../../models/food_stats.dart';
import '../../models/food_stats_entry.dart';
import '../drift/daily_food_stats/daily_food_stats_dao.dart';
import '../services/firebase/firestore_food_stats_history_service.dart';

class FoodStatsHistoryRepository {
  final FirestoreFoodStatsHistoryService _service =
      FirestoreFoodStatsHistoryService.instance;

  DailyFoodStatsDao? _dao;

  FoodStatsHistoryRepository._internal();

  static final instance = FoodStatsHistoryRepository._internal();

  void attachDao(DailyFoodStatsDao dao) {
    _dao = dao;
  }

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime date) {
    if (_dao != null) {
      final dayId = DateTimeHelper.toDayMonthId(date);
      return _dao!.watchDayStats(dayId).map((row) {
        if (row == null) return null;
        return FoodStats(calories: row.totalCalories);
      });
    }
    return _service.watchCurrentDayDashboardFoodStats(date);
  }

  Stream<List<FoodStatsEntry>> watchYearStats({required int year}) {
    if (_dao != null) {
      return _dao!.watchYearStats(year).map((rows) {
        return rows.map((row) {
          return FoodStatsEntry(
            id: row.dayId,
            foodStats: FoodStats(calories: row.totalCalories),
            createdAt: Timestamp.fromDate(row.createdAt),
            lastUpdatedAt: Timestamp.fromDate(row.lastUpdatedAt),
          );
        }).toList();
      });
    }
    return _service.watchYearStats(year: year);
  }

  Future<List<FoodStatsEntry>> getAllFoodStats({required int year}) async {
    return _service.getAllFoodStats(year: year);
  }

  Future<void> deleteFoodStats({required DateTime date}) async {
    if (_dao != null) {
      final dayId = DateTimeHelper.toDayMonthId(date);
      await _dao!.deleteDayStats(dayId);
      return;
    }
    await _service.deleteFoodStats(cardDateTime: date);
  }
}
