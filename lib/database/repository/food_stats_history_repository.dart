import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/food_stats.dart';
import '../drift/consumed_food_history/consumed_food_history_dao.dart';
import '../services/firebase/firestore_food_stats_history_service.dart';

final foodStatsHistoryRepositoryProvider = Provider<FoodStatsHistoryRepository>((ref) {
  return FoodStatsHistoryRepository(dao: ref.watch(consumedFoodHistoryDaoProvider));
});

class FoodStatsHistoryRepository {
  final FirestoreFoodStatsHistoryService _service =
      FirestoreFoodStatsHistoryService.instance;

  final ConsumedFoodHistoryDao? _dao;

  FoodStatsHistoryRepository({ConsumedFoodHistoryDao? dao}) : _dao = dao;

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime date) {
    if (_dao != null) {
      return _dao.watchDayStats(date);
    }
    return _service.watchCurrentDayDashboardFoodStats(date);
  }

  Stream<List<DailyFoodStat>> watchYearStats({required int year}) {
    if (_dao != null) {
      return _dao.watchYearStats(year);
    }
    return _service.watchYearStats(year: year);
  }

  Future<void> deleteFoodStats({required DateTime date}) async {
    if (_dao != null) {
      await _dao.deleteFoodStatsForDay(date);
      return;
    }
    await _service.deleteFoodStats(cardDateTime: date);
  }
}
