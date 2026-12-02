import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'consumed_diet_foods/consumed_diet_foods_dao.dart';
import 'consumed_diet_foods/consumed_diet_foods_table.dart';
import 'daily_food_stats/daily_food_stats_dao.dart';
import 'daily_food_stats/daily_food_stats_table.dart';
import 'global_diet_foods/global_diet_foods_dao.dart';
import 'global_diet_foods/global_diet_foods_table.dart';

part 'local_database.g.dart';

final localDatabaseProvider = Provider((ref) {
  final db = LocalDatabase();
  ref.onDispose(() async {
    await db.close();
  });
  return db;
});

@DriftDatabase(
  tables: [GlobalDietFoods, ConsumedDietFoods, DailyFoodStats],
  daos: [GlobalDietFoodsDao, ConsumedDietFoodsDao, DailyFoodStatsDao],
)
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase([String dbName = 'calio_db'])
      : super(
          driftDatabase(
            name: dbName,
            native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
          ),
        );

  @override
  int get schemaVersion => 2;
}
