import 'package:drift/drift.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/diet_food.dart';
import '../../models/food_stats.dart';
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

  Stream<List<DietFood>> watchGlobalFoodList() {
    if (_dao != null) {
      return _dao!.watchGlobalFoods().map((rows) {
        return rows.map((row) {
          return DietFood(
            id: row.uuid,
            name: row.name,
            timestamp: Timestamp.fromDate(row.updatedAt),
            foodStats: FoodStats(calories: row.calories),
          );
        }).toList();
      });
    }
    return _service.watchGlobalFoodList();
  }

  Future<void> addToGlobalFoodList(DietFood food) async {
    if (_dao != null) {
      await _dao!.insertOrUpdateGlobalFood(
        GlobalDietFoodsCompanion(
          uuid: Value(food.id),
          name: Value(food.name),
          calories: Value(food.foodStats.calories),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return;
    }
    await _service.addGlobalFoodList(food);
  }

  Future<void> updateToGlobalFoodList(String id, DietFood food) async {
    if (_dao != null) {
      await _dao!.insertOrUpdateGlobalFood(
        GlobalDietFoodsCompanion(
          uuid: Value(id),
          name: Value(food.name),
          calories: Value(food.foodStats.calories),
          cloudSyncStatus: const Value(1),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return;
    }
    await _service.updateInGlobalFoodListItem(id, food);
  }

  Future<void> deleteToGlobalFoodList(String id) async {
    if (_dao != null) {
      await _dao!.softDeleteGlobalFood(id);
      return;
    }
    await _service.deleteFromGlobalFoodList(id);
  }

  Future<void> upsertGlobalFood(DietFood food) async {
    await addToGlobalFoodList(food);
  }
}
