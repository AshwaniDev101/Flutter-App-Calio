import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'consumed_food_history/consumed_food_history_dao.dart';
import 'consumed_food_history/consumed_food_history_table.dart';
import 'depository_foods/depository_foods_dao.dart';
import 'depository_foods/depository_foods_table.dart';

part 'local_database.g.dart';

final localDatabaseProvider = Provider((ref) {
  final db = LocalDatabase();
  ref.onDispose(() async {
    await db.close();
  });
  return db;
});

@DriftDatabase(
  tables: [DepositoryFoods, ConsumedFoodHistory],
  daos: [DepositoryFoodsDao, ConsumedFoodHistoryDao],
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
  int get schemaVersion => 1;
}
