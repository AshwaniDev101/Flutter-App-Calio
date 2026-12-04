// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consumed_food_history_dao.dart';

// ignore_for_file: type=lint
mixin _$ConsumedFoodHistoryDaoMixin on DatabaseAccessor<LocalDatabase> {
  $ConsumedFoodHistoryTable get consumedFoodHistory =>
      attachedDatabase.consumedFoodHistory;
  ConsumedFoodHistoryDaoManager get managers =>
      ConsumedFoodHistoryDaoManager(this);
}

class ConsumedFoodHistoryDaoManager {
  final _$ConsumedFoodHistoryDaoMixin _db;
  ConsumedFoodHistoryDaoManager(this._db);
  $$ConsumedFoodHistoryTableTableManager get consumedFoodHistory =>
      $$ConsumedFoodHistoryTableTableManager(
        _db.attachedDatabase,
        _db.consumedFoodHistory,
      );
}
