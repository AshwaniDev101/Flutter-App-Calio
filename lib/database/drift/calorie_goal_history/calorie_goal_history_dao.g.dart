// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calorie_goal_history_dao.dart';

// ignore_for_file: type=lint
mixin _$CalorieGoalHistoryDaoMixin on DatabaseAccessor<LocalDatabase> {
  $CalorieGoalHistoryTable get calorieGoalHistory =>
      attachedDatabase.calorieGoalHistory;
  CalorieGoalHistoryDaoManager get managers =>
      CalorieGoalHistoryDaoManager(this);
}

class CalorieGoalHistoryDaoManager {
  final _$CalorieGoalHistoryDaoMixin _db;
  CalorieGoalHistoryDaoManager(this._db);
  $$CalorieGoalHistoryTableTableManager get calorieGoalHistory =>
      $$CalorieGoalHistoryTableTableManager(
        _db.attachedDatabase,
        _db.calorieGoalHistory,
      );
}
