import '../../core/helpers/date_time_helper.dart';
import '../drift/consumed_diet_foods/consumed_diet_foods_dao.dart';
import '../drift/local_database.dart';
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
      return _dao!.watchConsumedFoodForDay(dayId);
    }
    return _service.watchConsumedFood(date);
  }

  Future<void> changeConsumedCount({
    required String uuid,
    required double deltaCount,
    required double itemCalories,
    required DateTime date,
  }) async {
    if (_dao != null) {
      final dayId = DateTimeHelper.toDayMonthId(date);
      await _dao!.changeConsumedCount(
        uuid: uuid,
        dayId: dayId,
        dateYear: date.year,
        deltaCount: deltaCount,
        itemCalories: itemCalories,
      );
      return;
    }
  }
}
