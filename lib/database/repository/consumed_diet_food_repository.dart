import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/helpers/date_time_helper.dart';
import '../../models/consumed_diet_food.dart';
import '../../models/food_stats.dart';
import '../drift/consumed_diet_foods/consumed_diet_foods_dao.dart';
import '../services/firebase/firestore_consumed_diet_food_service.dart';

class ConsumedDietFoodRepository {
  final FirestoreConsumedDietFoodService _service =
      FirestoreConsumedDietFoodService.instance;

  ConsumedDietFoodsDao? _dao;

  ConsumedDietFoodRepository._internal();

  static final instance = ConsumedDietFoodRepository._internal();

  void attachDao(ConsumedDietFoodsDao dao) {
    _dao = dao;
  }

  Stream<List<ConsumedDietFood>> watchConsumedFood(DateTime date) {
    if (_dao != null) {
      final dayId = DateTimeHelper.toDayMonthId(date);
      return _dao!.watchConsumedFoodForDay(dayId).map((rows) {
        return rows.map((row) {
          return ConsumedDietFood(
            id: row.uuid,
            count: row.count,
            timestamp: Timestamp.fromDate(row.updatedAt),
            foodStats: FoodStats(calories: row.calories),
          );
        }).toList();
      });
    }
    return _service.watchConsumedFood(date);
  }

  Future<void> changeConsumedCount(
    double deltaCount,
    ConsumedDietFood food,
    DateTime date,
  ) async {
    if (_dao != null) {
      final dayId = DateTimeHelper.toDayMonthId(date);
      await _dao!.changeConsumedCount(
        uuid: food.id,
        dayId: dayId,
        dateYear: date.year,
        deltaCount: deltaCount,
        itemCalories: food.foodStats.calories,
      );
      return;
    }
    await _service.changeConsumedFoodCount(deltaCount, food, date);
  }

  Future<void> updateConsumedFood(
    ConsumedDietFood newConsumedFoodItem,
    ConsumedDietFood oldConsumedFoodItem,
    DateTime dateTime,
  ) async {
    if (_dao != null) {
      final dayId = DateTimeHelper.toDayMonthId(dateTime);
      final deltaCount = newConsumedFoodItem.count - oldConsumedFoodItem.count;
      await _dao!.changeConsumedCount(
        uuid: newConsumedFoodItem.id,
        dayId: dayId,
        dateYear: dateTime.year,
        deltaCount: deltaCount,
        itemCalories: newConsumedFoodItem.foodStats.calories,
      );
      return;
    }
    await _service.updateConsumedFood(
      newConsumedFoodItem,
      oldConsumedFoodItem,
      dateTime,
    );
  }
}
