import '../../core/helpers/date_time_helper.dart';
import '../../features/calorie_counter/models/food_stats.dart';
import '../drift/daily_food_stats/daily_food_stats_dao.dart';
import '../drift/local_database.dart';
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

  Stream<List<DailyFoodStat>> watchYearStats({required int year}) {
    if (_dao != null) {
      return _dao!.watchYearStats(year);
    }
    return Stream.value([]);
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
