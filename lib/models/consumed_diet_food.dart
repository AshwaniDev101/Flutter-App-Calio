import 'package:cloud_firestore/cloud_firestore.dart';
import 'diet_food.dart';
import 'food_stats.dart';

class ConsumedDietFood {
  final int version;
  final String id;
  final double count;
  final Timestamp timestamp;
  final FoodStats foodStats;

  ConsumedDietFood({
    this.version = 0,
    required this.id,
    required this.count,
    required this.timestamp,
    required this.foodStats,
  });

  ConsumedDietFood copyWith({
    int? version,
    String? id,
    double? count,
    Timestamp? timestamp,
    FoodStats? foodStats,
  }) {
    return ConsumedDietFood(
      version: version ?? this.version,
      id: id ?? this.id,
      count: count ?? this.count,
      timestamp: timestamp ?? this.timestamp,
      foodStats: foodStats ?? this.foodStats,
    );
  }

  /// Creates a ConsumedDietFood from a map
  factory ConsumedDietFood.fromMap(Map<String, dynamic> map) {
    final rawTs = map['timestamp'] ?? map['createdAt'] ?? map['lastUpdatedAt'];
    final Timestamp ts = (rawTs is Timestamp) ? rawTs : Timestamp.now();

    return ConsumedDietFood(
      version: map['version'] ?? 0,
      id: map['id'] ?? '',
      count: (map['count'] as num?)?.toDouble() ?? 1.0,
      timestamp: ts,
      foodStats: FoodStats.fromMap(map['foodStats'] ?? {}),
    );
  }

  /// Converts ConsumedDietFood to map for storage
  Map<String, dynamic> toMap() {
    return {
      'version': version,
      'id': id,
      'timestamp': timestamp,
      'count': count,
      'foodStats': foodStats.toMap(),
    };
  }

  /// Creates a ConsumedDietFood from a DietFood object
  factory ConsumedDietFood.fromDietFood(DietFood food) {
    return ConsumedDietFood(
      version: food.version,
      id: food.id,
      count: 0.0,
      timestamp: food.timestamp,
      foodStats: food.foodStats,
    );
  }
}
