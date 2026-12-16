class FoodStats {
  final int version;
  final double calories;

  const FoodStats({
    this.version = 0,
    required this.calories,
  });

  const FoodStats.empty()
      : version = 0,
        calories = 0.0;

  FoodStats sum(FoodStats other) {
    return FoodStats(
      version: version,
      calories: calories + other.calories,
    );
  }

  factory FoodStats.fromMap(Map<String, dynamic> map) {
    return FoodStats(
      version: map['version'] ?? 0,
      calories: (map['calories'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'version': version,
      'calories': calories,
    };
  }

  FoodStats copyWith({
    int? version,
    double? calories,
  }) {
    return FoodStats(
      version: version ?? this.version,
      calories: calories ?? this.calories,
    );
  }
}

class DailyFoodStat {
  final String date;
  final double totalCalories;

  const DailyFoodStat({
    required this.date,
    required this.totalCalories,
  });
}
