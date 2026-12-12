import 'package:drift/drift.dart';

import '../drift/depository_foods/depository_foods_dao.dart';
import '../drift/local_database.dart';
import '../services/firebase/firestore_depository_diet_food_service.dart';

class DepositoryFoodRepository {
  final FirestoreDepositoryDietFoodService _service =
      FirestoreDepositoryDietFoodService.instance;

  DepositoryFoodsDao? _dao;

  DepositoryFoodRepository._internal();

  static final instance = DepositoryFoodRepository._internal();

  void attachDao(DepositoryFoodsDao dao) {
    _dao = dao;
  }

  Future<T> runInTransaction<T>(Future<T> Function() action) async {
    if (_dao != null) {
      return _dao!.attachedDatabase.transaction(action);
    }
    return action();
  }

  Stream<List<DepositoryFood>> watchDepositoryFoodList() {
    if (_dao != null) {
      return _dao!.watchDepositoryFoods();
    }
    return _service.watchDepositoryFoodList();
  }

  Future<List<DepositoryFood>> searchDepositoryFoods(String query) async {
    if (_dao != null) {
      return _dao!.searchDepositoryFoods(query);
    }
    return [];
  }

  Future<void> addToDepositoryFoodList(
    String uuid,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency, {
    String description = '',
  }) async {
    if (_dao != null) {
      await _dao!.insertOrUpdateDepositoryFood(
        DepositoryFoodsCompanion(
          uuid: Value(uuid),
          name: Value(name),
          description: Value(description),
          calories: Value(calories),
          measurementValue: Value(measurementValue),
          measurementType: Value(measurementType),
          price: Value(price),
          currency: Value(currency),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return;
    }
    await _service.addDepositoryFoodToCloud(
      uuid,
      name,
      calories,
      measurementValue,
      description: description,
      measurementType: measurementType,
      price: price,
      currency: currency,
    );
  }

  Future<void> updateToDepositoryFoodList(
    String id,
    String name,
    double calories,
    double measurementValue,
    String measurementType,
    double price,
    String currency, {
    String description = '',
  }) async {
    if (_dao != null) {
      await _dao!.insertOrUpdateDepositoryFood(
        DepositoryFoodsCompanion(
          uuid: Value(id),
          name: Value(name),
          description: Value(description),
          calories: Value(calories),
          measurementValue: Value(measurementValue),
          measurementType: Value(measurementType),
          price: Value(price),
          currency: Value(currency),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return;
    }
    await _service.addDepositoryFoodToCloud(
      id,
      name,
      calories,
      measurementValue,
      description: description,
      measurementType: measurementType,
      price: price,
      currency: currency,
    );
  }

  Stream<List<DepositoryFood>> watchTrashDepositoryFoodList() {
    if (_dao != null) {
      return _dao!.watchTrashDepositoryFoods();
    }
    return Stream.value([]);
  }

  Future<void> deleteToDepositoryFoodList(String id) async {
    if (_dao != null) {
      await _dao!.softDeleteDepositoryFood(id);
      return;
    }
    await _service.deleteFromDepositoryFoodList(id);
  }

  Future<void> restoreDepositoryFood(String id) async {
    if (_dao != null) {
      await _dao!.restoreDepositoryFood(id);
    }
  }

  Future<void> hardDeleteDepositoryFood(Iterable<String> uuids) async {
    if (_dao != null) {
      await _dao!.markAsPendingTombstone(uuids);
      return;
    }
    for (final id in uuids) {
      await _service.deleteFromDepositoryFoodList(id);
    }
  }

  Future<void> emptyTrash() async {
    if (_dao != null) {
      await _dao!.emptyLocalTrash();
    }
  }
}
