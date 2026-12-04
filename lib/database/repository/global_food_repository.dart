import 'package:drift/drift.dart';

import '../drift/global_foods/global_foods_dao.dart';
import '../drift/local_database.dart';
import '../services/firebase/firestore_global_diet_food_service.dart';

class GlobalFoodRepository {
  final FirestoreGlobalDietFoodService _service =
      FirestoreGlobalDietFoodService.instance;

  GlobalFoodsDao? _dao;

  GlobalFoodRepository._internal();

  static final instance = GlobalFoodRepository._internal();

  void attachDao(GlobalFoodsDao dao) {
    _dao = dao;
  }

  Stream<List<GlobalFood>> watchGlobalFoodList() {
    if (_dao != null) {
      return _dao!.watchGlobalFoods();
    }
    return _service.watchGlobalFoodList();
  }

  Future<List<GlobalFood>> searchGlobalFoods(String query) async {
    if (_dao != null) {
      return _dao!.searchGlobalFoods(query);
    }
    return [];
  }

  Future<void> addToGlobalFoodList(String uuid, String name, double calories, double weight) async {
    if (_dao != null) {
      await _dao!.insertOrUpdateGlobalFood(
        GlobalFoodsCompanion(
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
        GlobalFoodsCompanion(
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

  Stream<List<GlobalFood>> watchTrashGlobalFoodList() {
    if (_dao != null) {
      return _dao!.watchTrashGlobalFoods();
    }
    return Stream.value([]);
  }

  Future<void> deleteToGlobalFoodList(String id) async {
    if (_dao != null) {
      await _dao!.softDeleteGlobalFood(id);
      return;
    }
    await _service.deleteFromGlobalFoodList(id);
  }

  Future<void> restoreGlobalFood(String id) async {
    if (_dao != null) {
      await _dao!.restoreGlobalFood(id);
    }
  }

  Future<void> hardDeleteGlobalFood(Iterable<String> uuids) async {
    if (_dao != null) {
      await _dao!.markAsPendingTombstone(uuids);
      return;
    }
    for (final id in uuids) {
      await _service.deleteFromGlobalFoodList(id);
    }
  }

  Future<void> emptyTrash() async {
    if (_dao != null) {
      await _dao!.emptyLocalTrash();
    }
  }
}
