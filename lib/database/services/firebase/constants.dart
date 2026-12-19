/// Centralized collection and field names for Firestore.
class FirestoreConstants {
  FirestoreConstants._();

  // Roots & User
  static const String colUsers = 'users';
  static const String colHistory = 'history';
  static const String colData = 'data';
  static const String colConsumedList = 'food_consumed_list';
  static const String colGlobalFoodList = 'food_list';
  static const String colCalorieGoalHistory = 'calorie_goal_history';
  static const String colSettings = 'settings';
  static const String docUserSettings = 'user_settings';

  // Common & Food Field Names
  static const String fieldId = 'id';
  static const String fieldUuid = 'uuid';
  static const String fieldDepositoryFoodId = 'depositoryFoodId';
  static const String fieldGlobalFoodId = 'globalFoodId';
  static const String fieldFoodStats = 'foodStats';
  static const String fieldName = 'name';
  static const String fieldDescription = 'description';
  static const String fieldCalories = 'calories';
  static const String fieldMeasurementValue = 'measurementValue';
  static const String fieldWeight = 'weight';
  static const String fieldMeasurementType = 'measurementType';
  static const String fieldPrice = 'price';
  static const String fieldCurrency = 'currency';
  static const String fieldQuantity = 'quantity';
  static const String fieldCount = 'count';
  static const String fieldConsumedAt = 'consumedAt';
  static const String fieldCreatedAt = 'createdAt';
  static const String fieldUpdatedAt = 'updatedAt';
  static const String fieldLastUpdatedAt = 'lastUpdatedAt';
  static const String fieldDeletedAt = 'deletedAt';
  static const String fieldIsHardDeleted = 'isHardDeleted';
  static const String fieldVersion = 'version';
  static const String fieldTimestamp = 'timestamp';
}
