// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'depository_foods_dao.dart';

// ignore_for_file: type=lint
mixin _$DepositoryFoodsDaoMixin on DatabaseAccessor<LocalDatabase> {
  $DepositoryFoodsTable get depositoryFoods => attachedDatabase.depositoryFoods;
  DepositoryFoodsDaoManager get managers => DepositoryFoodsDaoManager(this);
}

class DepositoryFoodsDaoManager {
  final _$DepositoryFoodsDaoMixin _db;
  DepositoryFoodsDaoManager(this._db);
  $$DepositoryFoodsTableTableManager get depositoryFoods =>
      $$DepositoryFoodsTableTableManager(
        _db.attachedDatabase,
        _db.depositoryFoods,
      );
}
