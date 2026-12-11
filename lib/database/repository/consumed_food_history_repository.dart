import '../drift/consumed_food_history/consumed_food_history_dao.dart';
import '../drift/local_database.dart';
import '../services/firebase/firestore_consumed_diet_food_service.dart';

class ConsumedFoodHistoryRepository {
  final FirestoreConsumedDietFoodService _service =
      FirestoreConsumedDietFoodService.instance;

  ConsumedFoodHistoryDao? _dao;

  ConsumedFoodHistoryRepository._internal();

  static final instance = ConsumedFoodHistoryRepository._internal();

  void attachDao(ConsumedFoodHistoryDao dao) {
    _dao = dao;
  }

  Stream<List<ConsumedFoodHistoryEntry>> watchConsumedFood(DateTime date) {
    if (_dao != null) {
      return _dao!.watchConsumedFoodForDay(date);
    }
    return _service.watchConsumedFood(date);
  }

  Future<void> changeConsumedCount({
    required String depositoryFoodId,
    required String name,
    required double itemCalories,
    required double itemMeasurementValue,
    required String itemMeasurementType,
    required double itemPrice,
    required String itemCurrency,
    required double deltaCount,
    required DateTime date,
  }) async {
    if (_dao != null) {
      await _dao!.changeConsumedCount(
        depositoryFoodId: depositoryFoodId,
        name: name,
        itemCalories: itemCalories,
        itemMeasurementValue: itemMeasurementValue,
        itemMeasurementType: itemMeasurementType,
        itemPrice: itemPrice,
        itemCurrency: itemCurrency,
        deltaCount: deltaCount,
        dateTime: date,
      );
      return;
    }
  }

  Future<void> softDeleteConsumedByDepositoryId(String depositoryFoodId) async {
    if (_dao != null) {
      await _dao!.softDeleteConsumedByDepositoryId(depositoryFoodId);
      return;
    }
  }
}
