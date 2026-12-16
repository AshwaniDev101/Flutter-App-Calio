class FoodItemDisplay {
  final String id;
  final String? consumedEntryUuid;
  final String? depositoryFoodId;
  final String name;
  final String description;
  final double calories;
  final double measurementValue;
  final String measurementType;
  final double price;
  final String currency;
  final double count;

  FoodItemDisplay({
    required this.id,
    this.consumedEntryUuid,
    this.depositoryFoodId,
    required this.name,
    this.description = '',
    required this.calories,
    required this.measurementValue,
    required this.measurementType,
    required this.price,
    required this.currency,
    required this.count,
  });

  bool get isLoggedOnDay => consumedEntryUuid != null;
  bool get isCatalogOnly => consumedEntryUuid == null;

  FoodItemDisplay copyWith({
    String? id,
    String? consumedEntryUuid,
    String? depositoryFoodId,
    String? name,
    String? description,
    double? calories,
    double? measurementValue,
    String? measurementType,
    double? price,
    String? currency,
    double? count,
  }) {
    return FoodItemDisplay(
      id: id ?? this.id,
      consumedEntryUuid: consumedEntryUuid ?? this.consumedEntryUuid,
      depositoryFoodId: depositoryFoodId ?? this.depositoryFoodId,
      name: name ?? this.name,
      description: description ?? this.description,
      calories: calories ?? this.calories,
      measurementValue: measurementValue ?? this.measurementValue,
      measurementType: measurementType ?? this.measurementType,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      count: count ?? this.count,
    );
  }
}
