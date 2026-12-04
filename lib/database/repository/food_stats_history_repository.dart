import '../../features/home/models/food_stats.dart';
import '../drift/consumed_food_history/consumed_food_history_dao.dart';
import '../services/firebase/firestore_food_stats_history_service.dart';

class FoodStatsHistoryRepository {
  final FirestoreFoodStatsHistoryService _service =
      FirestoreFoodStatsHistoryService.instance;

  ConsumedFoodHistoryDao? _dao;

  FoodStatsHistoryRepository._internal();

  static final instance = FoodStatsHistoryRepository._internal();

  void attachDao(ConsumedFoodHistoryDao dao) {
    _dao = dao;
  }

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime date) {
    if (_dao != null) {
      return _dao!.watchDayStats(date);
    }
    return _service.watchCurrentDayDashboardFoodStats(date);
  }

  Stream<List<DailyFoodStat>> watchYearStats({required int year}) {
    if (_dao != null) {
      return _dao!.watchYearStats(year);
    }
    return _service.watchYearStats(year: year);
  }

  Future<void> deleteFoodStats({required DateTime date}) async {
    if (_dao != null) {
      await _dao!.deleteFoodStatsForDay(date);
      return;
    }
    await _service.deleteFoodStats(cardDateTime: date);
  }
}
