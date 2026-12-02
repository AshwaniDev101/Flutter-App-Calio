import 'package:drift/drift.dart';

import '../drift/global_diet_foods/global_diet_foods_dao.dart';
import '../drift/local_database.dart';
import '../services/firebase/firestore_global_diet_food_service.dart';

class GlobalDietFoodRepository {
  final FirestoreGlobalDietFoodService _service =
      FirestoreGlobalDietFoodService.instance;

  GlobalDietFoodsDao? _dao;

  GlobalDietFoodRepository._internal();

  static final instance = GlobalDietFoodRepository._internal();

  void attachDao(GlobalDietFoodsDao dao) {
    _dao = dao;
  }

  Stream<List<GlobalDietFood>> watchGlobalFoodList() {
    if (_dao != null) {
      return _dao!.watchGlobalFoods();
    }
    return _service.watchGlobalFoodList();
  }

  Future<void> addToGlobalFoodList(String uuid, String name, double calories, double weight) async {
    if (_dao != null) {
      await _dao!.insertOrUpdateGlobalFood(
        GlobalDietFoodsCompanion(
          uuid: Value(uuid),
          name: Value(name),
          calories: Value(calories),
          weight: Value(weight),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return;
    }
    await _service.addGlobalFoodToCloud(uuid, name, calories, weight);
  }

  Future<void> updateToGlobalFoodList(String id, String name, double calories, double weight) async {
    if (_dao != null) {
      await _dao!.insertOrUpdateGlobalFood(
        GlobalDietFoodsCompanion(
          uuid: Value(id),
          name: Value(name),
          calories: Value(calories),
          weight: Value(weight),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return;
    }
    await _service.addGlobalFoodToCloud(id, name, calories, weight);
  }

  Future<void> deleteToGlobalFoodList(String id) async {
    if (_dao != null) {
      await _dao!.softDeleteGlobalFood(id);
      return;
    }
    await _service.deleteFromGlobalFoodList(id);
  }
}
