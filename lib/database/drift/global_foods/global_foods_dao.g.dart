// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'global_foods_dao.dart';

// ignore_for_file: type=lint
mixin _$GlobalFoodsDaoMixin on DatabaseAccessor<LocalDatabase> {
  $GlobalFoodsTable get globalFoods => attachedDatabase.globalFoods;
  GlobalFoodsDaoManager get managers => GlobalFoodsDaoManager(this);
}

class GlobalFoodsDaoManager {
  final _$GlobalFoodsDaoMixin _db;
  GlobalFoodsDaoManager(this._db);
  $$GlobalFoodsTableTableManager get globalFoods =>
      $$GlobalFoodsTableTableManager(_db.attachedDatabase, _db.globalFoods);
}
