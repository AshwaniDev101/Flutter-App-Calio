import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drift/consumed_food_history/consumed_food_history_dao.dart';
import '../drift/local_database.dart';
import '../services/firebase/firestore_consumed_diet_food_service.dart';

final consumedFoodHistoryRepositoryProvider = Provider<ConsumedFoodHistoryRepository>((ref) {
  return ConsumedFoodHistoryRepository(dao: ref.watch(consumedFoodHistoryDaoProvider));
});

class ConsumedFoodHistoryRepository {
  final FirestoreConsumedDietFoodService _service =
      FirestoreConsumedDietFoodService.instance;

  final ConsumedFoodHistoryDao? _dao;

  ConsumedFoodHistoryRepository({ConsumedFoodHistoryDao? dao}) : _dao = dao;

  Stream<List<ConsumedFoodHistoryEntry>> watchConsumedFood(DateTime date) {
    if (_dao != null) {
      return _dao.watchConsumedFoodForDay(date);
    }
    return _service.watchConsumedFood(date);
  }

  Future<void> changeConsumedCount({
    String? consumedEntryUuid,
    String? depositoryFoodId,
    required String name,
    String itemDescription = '',
    required double itemCalories,
    required double itemMeasurementValue,
    required String itemMeasurementType,
    required double itemPrice,
    required String itemCurrency,
    required double deltaCount,
    required DateTime date,
    bool? softDeleteOnZero = true,
  }) async {
    if (_dao != null) {
      await _dao.changeConsumedCount(
        consumedEntryUuid: consumedEntryUuid,
        depositoryFoodId: depositoryFoodId,
        name: name,
        itemDescription: itemDescription,
        itemCalories: itemCalories,
        itemMeasurementValue: itemMeasurementValue,
        itemMeasurementType: itemMeasurementType,
        itemPrice: itemPrice,
        itemCurrency: itemCurrency,
        deltaCount: deltaCount,
        dateTime: date,
        softDeleteOnZero: softDeleteOnZero,
      );
      return;
    }
  }

  Future<String?> insertLocalConsumedFood({
    String? depositoryFoodId,
    required String name,
    String description = '',
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
    required double quantity,
    required DateTime date,
  }) async {
    if (_dao != null) {
      return _dao.insertLocalConsumedFood(
        depositoryFoodId: depositoryFoodId,
        name: name,
        description: description,
        calories: calories,
        measurementValue: measurementValue,
        measurementType: measurementType,
        price: price,
        currency: currency,
        quantity: quantity,
        dateTime: date,
      );
    }
    return null;
  }

  Future<void> updateConsumedEntryDetails({
    required String uuid,
    required String name,
    String description = '',
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
  }) async {
    if (_dao != null) {
      await _dao.updateConsumedEntryDetails(
        uuid: uuid,
        name: name,
        description: description,
        calories: calories,
        measurementValue: measurementValue,
        measurementType: measurementType,
        price: price,
        currency: currency,
      );
    }
  }

  Future<void> updateTodayConsumedByDepositoryId({
    required String depositoryFoodId,
    required String name,
    String description = '',
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
  }) async {
    if (_dao != null) {
      await _dao.updateTodayConsumedByDepositoryId(
        depositoryFoodId: depositoryFoodId,
        name: name,
        description: description,
        calories: calories,
        measurementValue: measurementValue,
        measurementType: measurementType,
        price: price,
        currency: currency,
      );
    }
  }

  Future<void> softDeleteConsumedFood(String uuid) async {
    if (_dao != null) {
      await _dao.softDeleteConsumedFood(uuid);
    }
  }

  Future<void> softDeleteTodayConsumedByDepositoryId(String depositoryFoodId) async {
    if (_dao != null) {
      await _dao.softDeleteTodayConsumedByDepositoryId(depositoryFoodId);
      return;
    }
  }

  Future<void> softDeleteConsumedByDepositoryId(String depositoryFoodId) async {
    if (_dao != null) {
      await _dao.softDeleteConsumedByDepositoryId(depositoryFoodId);
      return;
    }
  }
}
