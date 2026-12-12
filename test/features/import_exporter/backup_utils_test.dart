import 'dart:convert';
import 'dart:io';

import 'package:calio/core/config/calorie_config.dart';
import 'package:calio/core/config/user_settings.dart';
import 'package:calio/database/drift/calorie_goal_history/calorie_goal_history_dao.dart';
import 'package:calio/database/drift/consumed_food_history/consumed_food_history_dao.dart';
import 'package:calio/database/drift/depository_foods/depository_foods_dao.dart';
import 'package:calio/database/drift/local_database.dart';
import 'package:calio/database/repository/user_settings_repository.dart';
import 'package:calio/features/import_exporter/data/backup_service.dart';
import 'package:calio/features/import_exporter/data/backup_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDepositoryFoodsDao extends Fake implements DepositoryFoodsDao {
  List<DepositoryFood> foods = [];
  List<DepositoryFood> lastImported = [];

  @override
  Future<List<DepositoryFood>> getAllDepositoryFoods() async => foods;

  @override
  Future<void> importDepositoryFoods(List<DepositoryFood> entries) async {
    lastImported = entries;
    foods = entries;
  }
}

class _FakeConsumedFoodHistoryDao extends Fake
    implements ConsumedFoodHistoryDao {
  List<ConsumedFoodHistoryEntry> history = [];
  List<ConsumedFoodHistoryEntry> lastImported = [];

  @override
  Future<List<ConsumedFoodHistoryEntry>> getAllConsumedFoods() async => history;

  @override
  Future<void> importConsumedFoods(
    List<ConsumedFoodHistoryEntry> entries,
  ) async {
    lastImported = entries;
    history = entries;
  }
}

class _FakeCalorieGoalHistoryDao extends Fake
    implements CalorieGoalHistoryDao {
  List<CalorieGoalHistoryEntry> rules = [];
  List<CalorieGoalHistoryEntry> lastImported = [];

  @override
  Future<List<CalorieGoalHistoryEntry>> getAllRules() async => rules;

  @override
  Future<void> importRules(List<CalorieGoalHistoryEntry> entries) async {
    lastImported = entries;
    rules = entries;
  }
}

void main() {
  group('BackupUtils', () {
    test('inspectBackupFile handles malformed JSON with parseError', () {
      final preview = BackupUtils.inspectBackupFile('{bad json', 'json');
      expect(preview.isValid, isFalse);
      expect(preview.parseError, isNotNull);
    });

    test('inspectBackupFile strips UTF-8 BOM and detects history CSV by depositoryFoodId', () {
      const csv = '\uFEFFuuid,depositoryFoodId,name,calories,weight,quantity,consumedAt,version,createdAt,updatedAt\n'
          'h1,f1,Oats,150.0,40.0,2.0,2026-12-01T08:00:00.000Z,1,2026-12-01T08:00:00.000Z,2026-12-01T08:00:00.000Z\n';

      final preview = BackupUtils.inspectBackupFile(csv, 'csv');
      expect(preview.isValid, isTrue);
      expect(preview.historyCount, 1);
      expect(preview.globalFoodsCount, 0);
      expect(preview.rawHistoryMaps.first['depositoryFoodId'], 'f1');
    });

    test('sanitizeDepositoryFood handles numeric/bool/empty names, string numbers, and sets cloudSyncStatus=1', () {
      final foodFromIntName = BackupUtils.sanitizeDepositoryFood({
        'uuid': 12345,
        'name': 100,
        'calories': '245.5',
        'weight': '80',
        'version': '2',
        'createdAt': 1767225600000,
        'cloudSyncStatus': 0,
      });

      expect(foodFromIntName.uuid, '12345');
      expect(foodFromIntName.name, '100');
      expect(foodFromIntName.description, '');
      expect(foodFromIntName.calories, 245.5);
      expect(foodFromIntName.measurementValue, 80.0);
      expect(foodFromIntName.measurementType, 'g');
      expect(foodFromIntName.price, 0.0);
      expect(foodFromIntName.currency, '₹');
      expect(foodFromIntName.version, 2);
      expect(foodFromIntName.cloudSyncStatus, 1);

      final foodFromEmpty = BackupUtils.sanitizeDepositoryFood({
        'uuid': '   ',
        'name': '',
        'calories': double.nan,
      });
      expect(foodFromEmpty.uuid, isNotEmpty);
      expect(foodFromEmpty.name, 'Untitled Food');
      expect(foodFromEmpty.calories, 0.0);
    });

    test('sanitizeConsumedHistory supports legacy globalFoodId, empty depositoryFoodId, and CSV types', () {
      final entry = BackupUtils.sanitizeConsumedHistory({
        'uuid': 'h-1',
        'depositoryFoodId': '',
        'globalFoodId': 'legacy-food-1',
        'name': true,
        'calories': '120',
        'weight': 50,
        'quantity': '1.5',
        'consumedAt': '2026-12-01T12:30:00.000Z',
        'cloudSyncStatus': 0,
      });

      expect(entry.uuid, 'h-1');
      expect(entry.depositoryFoodId, 'legacy-food-1');
      expect(entry.name, 'true');
      expect(entry.calories, 120.0);
      expect(entry.measurementValue, 50.0);
      expect(entry.measurementType, 'g');
      expect(entry.quantity, 1.5);
      expect(entry.cloudSyncStatus, 1);
    });

    test('prepareForDuplicateImport remaps depositoryFoodId even when legacy globalFoodId is used', () {
      final foods = [
        {'uuid': 'food-a', 'name': 'Apple'},
      ];
      final history = [
        {'uuid': 'hist-1', 'depositoryFoodId': '', 'globalFoodId': 'food-a', 'name': 'Apple'},
      ];

      BackupUtils.prepareForDuplicateImport(
        foodMaps: foods,
        historyMaps: history,
      );

      expect(foods.first['uuid'], isNot('food-a'));
      expect(history.first['uuid'], isNot('hist-1'));
      expect(history.first['depositoryFoodId'], foods.first['uuid']);
    });

    test('trySanitizeGoalRule validates effectiveDate and strict threshold ordering', () {
      expect(
        BackupUtils.trySanitizeGoalRule({
          'effectiveDate': '2026-02-31',
          'minimumGoalCalories': 1500,
          'maximumGoalCalories': 1700,
          'exceededCalories': 2500,
          'maxCalories': 3500,
        }),
        isNull,
      );

      expect(
        BackupUtils.trySanitizeGoalRule({
          'effectiveDate': '2026-05-01',
          'minimumGoalCalories': 1800,
          'maximumGoalCalories': 1700,
          'exceededCalories': 2500,
          'maxCalories': 3500,
        }),
        isNull,
      );

      final valid = BackupUtils.trySanitizeGoalRule({
        'effectiveDate': '2026-05-01',
        'minimumGoalCalories': '1500',
        'maximumGoalCalories': 1800,
        'exceededCalories': 2400,
        'maxCalories': 3200,
        'cloudSyncStatus': 0,
      });
      expect(valid, isNotNull);
      expect(valid!.effectiveDate, '2026-05-01');
      expect(valid.minimumGoalCalories, 1500.0);
      expect(valid.cloudSyncStatus, 1);
    });
  });

  group('BackupService', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('calio_backup_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('CSV history export preserves depositoryFoodId and round-trips cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settingsRepo = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectory: tempDir,
      );

      final foodsDao = _FakeDepositoryFoodsDao();
      final historyDao = _FakeConsumedFoodHistoryDao();
      final goalDao = _FakeCalorieGoalHistoryDao();

      final now = DateTime.utc(2026, 12, 10, 9, 30);
      historyDao.history = [
        ConsumedFoodHistoryEntry(
          uuid: 'h-uuid-1',
          depositoryFoodId: 'f-uuid-1',
          name: '100',
          description: 'With almonds',
          calories: 250.0,
          measurementValue: 100.0,
          measurementType: 'ml',
          price: 45.0,
          currency: '₹',
          quantity: 2.0,
          consumedAt: now,
          version: 1,
          createdAt: now,
          updatedAt: now,
          deletedAt: null,
          isHardDeleted: false,
          cloudSyncStatus: 0,
        ),
      ];
      goalDao.rules = [
        CalorieGoalHistoryEntry(
          effectiveDate: '1970-01-01',
          minimumGoalCalories: 1500,
          maximumGoalCalories: 1700,
          exceededCalories: 2500,
          maxCalories: 3500,
          updatedAt: now,
          cloudSyncStatus: 0,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          depositoryFoodsDaoProvider.overrideWithValue(foodsDao),
          consumedFoodHistoryDaoProvider.overrideWithValue(historyDao),
          calorieGoalHistoryDaoProvider.overrideWithValue(goalDao),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(backupServiceProvider);

      expect(
        () => service.generateBackup(
          format: ExportFormat.csv,
          scope: ExportScope.all,
        ),
        throwsArgumentError,
      );

      final csvExport = await service.generateBackup(
        format: ExportFormat.csv,
        scope: ExportScope.historyOnly,
      );

      expect(csvExport.extension, 'csv');
      expect(csvExport.foodsCount, 0);
      expect(csvExport.historyCount, 1);
      expect(csvExport.content, contains('depositoryFoodId'));
      expect(csvExport.content, contains('f-uuid-1'));

      final preview = BackupUtils.inspectBackupFile(csvExport.content, 'csv');
      expect(preview.historyCount, 1);

      final imported = await service.executeImport(
        rawGlobalFoodMaps: preview.rawGlobalFoodMaps,
        rawHistoryMaps: preview.rawHistoryMaps,
        useFreshTimestamp: false,
        importAsDuplicates: false,
      );

      expect(imported.importedHistory, 1);
      expect(historyDao.lastImported.single.depositoryFoodId, 'f-uuid-1');
      expect(historyDao.lastImported.single.name, '100');
      expect(historyDao.lastImported.single.description, 'With almonds');
      expect(historyDao.lastImported.single.cloudSyncStatus, 1);
    });

    test('CSV foods export preserves numeric-looking description formatting', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settingsRepo = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectory: tempDir,
      );

      final foodsDao = _FakeDepositoryFoodsDao();
      final historyDao = _FakeConsumedFoodHistoryDao();
      final goalDao = _FakeCalorieGoalHistoryDao();

      final now = DateTime.utc(2026, 12, 10, 9, 30);
      foodsDao.foods = [
        DepositoryFood(
          uuid: 'f-007',
          name: '007',
          description: '1.50',
          calories: 120.0,
          measurementValue: 50.0,
          measurementType: 'g',
          price: 0.0,
          currency: '₹',
          version: 1,
          createdAt: now,
          updatedAt: now,
          deletedAt: null,
          isHardDeleted: false,
          cloudSyncStatus: 0,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          depositoryFoodsDaoProvider.overrideWithValue(foodsDao),
          consumedFoodHistoryDaoProvider.overrideWithValue(historyDao),
          calorieGoalHistoryDaoProvider.overrideWithValue(goalDao),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(backupServiceProvider);
      final csvExport = await service.generateBackup(
        format: ExportFormat.csv,
        scope: ExportScope.foodsOnly,
      );
      final preview = BackupUtils.inspectBackupFile(csvExport.content, 'csv');
      await service.executeImport(
        rawGlobalFoodMaps: preview.rawGlobalFoodMaps,
        rawHistoryMaps: preview.rawHistoryMaps,
        useFreshTimestamp: false,
        importAsDuplicates: false,
      );

      expect(foodsDao.lastImported.single.name, '007');
      expect(foodsDao.lastImported.single.description, '1.50');
    });

    test('JSON full export and import round-trips foods, history, goal rules, and userSettings', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settingsRepo = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectory: tempDir,
      );
      await settingsRepo.saveSettings(
        UserSettings(
          isMale: false,
          weightKg: 62.0,
          heightCm: 165.0,
          ageYears: 27.0,
          activityIndex: 2,
          deficitKcal: 350.0,
          useRecommendedThresholds: false,
          relativeTickSpacing: false,
        ),
      );

      final foodsDao = _FakeDepositoryFoodsDao();
      final historyDao = _FakeConsumedFoodHistoryDao();
      final goalDao = _FakeCalorieGoalHistoryDao();

      final now = DateTime.utc(2026, 12, 10, 12, 0);
      foodsDao.foods = [
        DepositoryFood(
          uuid: 'food-1',
          name: 'Greek Yogurt',
          description: 'High protein',
          calories: 130.0,
          measurementValue: 150.0,
          measurementType: 'g',
          price: 60.0,
          currency: '₹',
          version: 1,
          createdAt: now,
          updatedAt: now,
          deletedAt: null,
          isHardDeleted: false,
          cloudSyncStatus: 0,
        ),
      ];
      historyDao.history = [
        ConsumedFoodHistoryEntry(
          uuid: 'hist-1',
          depositoryFoodId: 'food-1',
          name: 'Greek Yogurt',
          description: 'High protein',
          calories: 130.0,
          measurementValue: 150.0,
          measurementType: 'g',
          price: 60.0,
          currency: '₹',
          quantity: 1.0,
          consumedAt: now,
          version: 1,
          createdAt: now,
          updatedAt: now,
          deletedAt: null,
          isHardDeleted: false,
          cloudSyncStatus: 0,
        ),
      ];
      goalDao.rules = [
        CalorieGoalHistoryEntry(
          effectiveDate: '1970-01-01',
          minimumGoalCalories: 1400,
          maximumGoalCalories: 1650,
          exceededCalories: 2200,
          maxCalories: 3000,
          updatedAt: now,
          cloudSyncStatus: 0,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          depositoryFoodsDaoProvider.overrideWithValue(foodsDao),
          consumedFoodHistoryDaoProvider.overrideWithValue(historyDao),
          calorieGoalHistoryDaoProvider.overrideWithValue(goalDao),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(backupServiceProvider);
      final backup = await service.generateBackup(
        format: ExportFormat.json,
        scope: ExportScope.all,
      );

      expect(backup.foodsCount, 1);
      expect(backup.historyCount, 1);
      expect(backup.goalRulesCount, 1);
      expect(backup.hasUserSettings, isTrue);

      final decoded = jsonDecode(backup.content) as Map<String, dynamic>;
      expect(decoded['globalFoods'], hasLength(1));
      expect(decoded['consumedFoodHistory'], hasLength(1));
      expect(decoded['calorieGoalHistory'], hasLength(1));
      expect(decoded['userSettings'], isA<Map<String, dynamic>>());

      final preview = BackupUtils.inspectBackupFile(backup.content, 'json');
      expect(preview.isValid, isTrue);
      expect(preview.globalFoodsCount, 1);
      expect(preview.historyCount, 1);
      expect(preview.goalRulesCount, 1);
      expect(preview.hasUserSettings, isTrue);

      final importResult = await service.executeImport(
        rawGlobalFoodMaps: preview.rawGlobalFoodMaps,
        rawHistoryMaps: preview.rawHistoryMaps,
        rawGoalRuleMaps: preview.rawGoalRuleMaps,
        rawUserSettings: preview.rawUserSettings,
        useFreshTimestamp: false,
        importAsDuplicates: true,
      );

      expect(importResult.importedFoods, 1);
      expect(importResult.importedHistory, 1);
      expect(importResult.importedGoalRules, 1);
      expect(importResult.restoredUserSettings, isTrue);

      // Duplicate import generates new UUIDs and remaps depositoryFoodId
      expect(foodsDao.lastImported.single.uuid, isNot('food-1'));
      expect(
        historyDao.lastImported.single.depositoryFoodId,
        foodsDao.lastImported.single.uuid,
      );
      expect(foodsDao.lastImported.single.cloudSyncStatus, 1);
      expect(historyDao.lastImported.single.cloudSyncStatus, 1);
      expect(goalDao.lastImported.single.cloudSyncStatus, 1);
      expect(container.read(userSettingsProvider).weightKg, 62.0);
    });
  });
}
