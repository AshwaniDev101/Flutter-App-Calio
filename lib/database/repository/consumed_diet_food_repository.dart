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
      return _dao!.watchConsumedFoodForDay(date);
    }
    return _service.watchConsumedFood(date);
  }

  Future<void> changeConsumedCount({
    required String globalFoodId,
    required String name,
    required double itemCalories,
    required double itemWeight,
    required double deltaCount,
    required DateTime date,
  }) async {
    if (_dao != null) {
      await _dao!.changeConsumedCount(
        globalFoodId: globalFoodId,
        name: name,
        itemCalories: itemCalories,
        itemWeight: itemWeight,
        deltaCount: deltaCount,
        dateTime: date,
      );
      return;
    }
  }
}
