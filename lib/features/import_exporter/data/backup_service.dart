import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/sync/sync_orchestrator.dart';
import '../../../core/utils/logger.dart';
import '../../../database/drift/calorie_goal_history/calorie_goal_history_dao.dart';
import '../../../database/drift/consumed_food_history/consumed_food_history_dao.dart';
import '../../../database/drift/depository_foods/depository_foods_dao.dart';
import '../../../database/drift/local_database.dart';
import 'backup_utils.dart';

enum ExportFormat { json, csv }
enum ExportScope { all, foodsOnly, historyOnly }

/// Runs backup database writes inside a single Drift transaction in production,
/// and can be overridden in headless unit tests using fake DAOs.
final backupDatabaseTransactionProvider =
    Provider<Future<void> Function(Future<void> Function() action)>((ref) {
  final db = ref.read(localDatabaseProvider);
  return (action) => db.transaction(action);
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref);
});

class BackupService {
  final Ref ref;

  BackupService(this.ref);

  DepositoryFoodsDao get depositoryFoodsDao => ref.read(depositoryFoodsDaoProvider);
  ConsumedFoodHistoryDao get consumedFoodHistoryDao => ref.read(consumedFoodHistoryDaoProvider);
  CalorieGoalHistoryDao get calorieGoalHistoryDao => ref.read(calorieGoalHistoryDaoProvider);

  /// Loads identifiers of existing active records to detect duplicates and overwrites in preview.
  Future<ExistingBackupLookup> loadExistingLookup() async {
    final results = await Future.wait([
      depositoryFoodsDao.getAllDepositoryFoods(),
      consumedFoodHistoryDao.getAllConsumedFoods(),
      calorieGoalHistoryDao.getAllRules(),
    ]);

    final allFoods = results[0] as List<DepositoryFood>;
    final allHistory = results[1] as List<ConsumedFoodHistoryEntry>;
    final allGoalRules = results[2] as List<CalorieGoalHistoryEntry>;

    final foodUuids = <String>{};
    final foodCaloriesByName = <String, List<String>>{};
    for (final food in allFoods) {
      if (food.isHardDeleted) continue;
      foodUuids.add(food.uuid);
      if (food.deletedAt == null) {
        final normName = food.name.trim().toLowerCase();
        final calStr = food.calories == food.calories.roundToDouble()
            ? food.calories.toInt().toString()
            : food.calories.toStringAsFixed(1);
        foodCaloriesByName.putIfAbsent(normName, () => []).add(calStr);
      }
    }

    final historyUuids = <String>{};
    final historySignatures = <String>{};
    for (final entry in allHistory) {
      if (entry.isHardDeleted) continue;
      historyUuids.add(entry.uuid);
      if (entry.deletedAt == null) {
        historySignatures.add(
          BackupPreviewValidator.formatHistorySignature(
            name: entry.name,
            calories: entry.calories,
            measurementValue: entry.measurementValue,
            quantity: entry.quantity,
            consumedAt: entry.consumedAt,
          ),
        );
      }
    }

    final goalEffectiveDates =
        allGoalRules.map((rule) => rule.effectiveDate).toSet();

    return ExistingBackupLookup(
      foodUuids: foodUuids,
      foodCaloriesByNormalizedName: foodCaloriesByName,
      historyUuids: historyUuids,
      historySignatures: historySignatures,
      goalEffectiveDates: goalEffectiveDates,
    );
  }

  /// Generates backup file content string and file extension based on scope and format
  Future<({
    String content,
    String extension,
    int foodsCount,
    int historyCount,
    int goalRulesCount,
    bool hasUserSettings,
  })> generateBackup({
    required ExportFormat format,
    required ExportScope scope,
  }) async {
    if (format == ExportFormat.csv && scope == ExportScope.all) {
      throw ArgumentError(
        'CSV export supports only foodsOnly or historyOnly scope.',
      );
    }

    final allFoods = scope == ExportScope.historyOnly
        ? <DepositoryFood>[]
        : await depositoryFoodsDao.getAllDepositoryFoods();
    final allHistory = scope == ExportScope.foodsOnly
        ? <ConsumedFoodHistoryEntry>[]
        : await consumedFoodHistoryDao.getAllConsumedFoods();
    final allGoalRules =
        (format == ExportFormat.json && scope == ExportScope.all)
            ? await calorieGoalHistoryDao.getAllRules()
            : <CalorieGoalHistoryEntry>[];

    final foodsToExport = scope == ExportScope.historyOnly
        ? <DepositoryFood>[]
        : allFoods.where((f) => f.deletedAt == null && !f.isHardDeleted).toList();

    final historyToExport = scope == ExportScope.foodsOnly
        ? <ConsumedFoodHistoryEntry>[]
        : allHistory.where((h) => h.deletedAt == null && !h.isHardDeleted).toList();

    final userSettings = ref.read(userSettingsProvider);
    final includeUserSettings =
        format == ExportFormat.json && scope == ExportScope.all;

    if (format == ExportFormat.csv) {
      if (scope == ExportScope.foodsOnly && foodsToExport.isEmpty) {
        return (
          content: '',
          extension: '',
          foodsCount: 0,
          historyCount: 0,
          goalRulesCount: 0,
          hasUserSettings: false,
        );
      }
      if (scope == ExportScope.historyOnly && historyToExport.isEmpty) {
        return (
          content: '',
          extension: '',
          foodsCount: 0,
          historyCount: 0,
          goalRulesCount: 0,
          hasUserSettings: false,
        );
      }
    } else if (foodsToExport.isEmpty &&
        historyToExport.isEmpty &&
        allGoalRules.isEmpty &&
        !(includeUserSettings && userSettings.updateCounter > 0)) {
      return (
        content: '',
        extension: '',
        foodsCount: 0,
        historyCount: 0,
        goalRulesCount: 0,
        hasUserSettings: false,
      );
    }

    String fileContent = '';
    String extension = '';

    if (format == ExportFormat.json) {
      final Map<String, dynamic> exportPayload = {
        'version': BackupUtils.currentSchemaVersion,
        'appName': 'Calio',
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'globalFoods': foodsToExport.map((f) => f.toJson()).toList(),
        'consumedFoodHistory': historyToExport.map((h) => h.toJson()).toList(),
        if (allGoalRules.isNotEmpty)
          'calorieGoalHistory': allGoalRules.map((g) => g.toJson()).toList(),
        if (includeUserSettings)
          'userSettings': userSettings.toJson(includeSyncState: false),
      };

      fileContent = const JsonEncoder.withIndent('  ').convert(exportPayload);
      extension = 'json';
    } else if (format == ExportFormat.csv) {
      if (scope == ExportScope.foodsOnly) {
        final List<String> headers = [
          'uuid',
          'name',
          'description',
          'calories',
          'measurementValue',
          'measurementType',
          'price',
          'currency',
          'version',
          'createdAt',
          'updatedAt',
        ];
        final List<Map<String, dynamic>> rows = foodsToExport.map((f) => {
          'uuid': f.uuid,
          'name': f.name,
          'description': f.description,
          'calories': f.calories,
          'measurementValue': f.measurementValue,
          'measurementType': f.measurementType,
          'price': f.price,
          'currency': f.currency,
          'version': f.version,
          'createdAt': f.createdAt.toUtc().toIso8601String(),
          'updatedAt': f.updatedAt.toUtc().toIso8601String(),
        }).toList();
        fileContent = BackupUtils.encodeCsv(headers, rows);
      } else {
        final List<String> headers = [
          'uuid',
          'depositoryFoodId',
          'name',
          'description',
          'calories',
          'measurementValue',
          'measurementType',
          'price',
          'currency',
          'quantity',
          'consumedAt',
          'version',
          'createdAt',
          'updatedAt',
        ];
        final List<Map<String, dynamic>> rows = historyToExport.map((h) => {
          'uuid': h.uuid,
          'depositoryFoodId': h.depositoryFoodId,
          'name': h.name,
          'description': h.description,
          'calories': h.calories,
          'measurementValue': h.measurementValue,
          'measurementType': h.measurementType,
          'price': h.price,
          'currency': h.currency,
          'quantity': h.quantity,
          'consumedAt': h.consumedAt.toUtc().toIso8601String(),
          'version': h.version,
          'createdAt': h.createdAt.toUtc().toIso8601String(),
          'updatedAt': h.updatedAt.toUtc().toIso8601String(),
        }).toList();
        fileContent = BackupUtils.encodeCsv(headers, rows);
      }
      extension = 'csv';
    }

    final resultPayload = (
      content: fileContent,
      extension: extension,
      foodsCount: foodsToExport.length,
      historyCount: historyToExport.length,
      goalRulesCount: allGoalRules.length,
      hasUserSettings: includeUserSettings,
    );

    AppLogger.d(
      "BackupService: Generated $extension backup (scope: ${scope.name}) containing ${foodsToExport.length} foods, ${historyToExport.length} history entries, and ${allGoalRules.length} goal rules.",
    );
    return resultPayload;
  }

  /// Executes atomic database insertion/upsert for raw imported maps.
  /// Always bumps `updatedAt` to `now` so restored older backups win Cloud Sync LWW
  /// without altering `consumedAt` (unless [useFreshTimestamp] is true).
  Future<({
    int importedFoods,
    int importedHistory,
    int importedGoalRules,
    int skippedGoalRules,
    bool restoredUserSettings,
  })> executeImport({
    required List<Map<String, dynamic>> rawGlobalFoodMaps,
    required List<Map<String, dynamic>> rawHistoryMaps,
    List<Map<String, dynamic>> rawGoalRuleMaps = const [],
    Map<String, dynamic>? rawUserSettings,
    required bool useFreshTimestamp,
    required bool importAsDuplicates,
  }) async {
    final foodMaps =
        rawGlobalFoodMaps.map((e) => Map<String, dynamic>.from(e)).toList();
    final historyMaps =
        rawHistoryMaps.map((e) => Map<String, dynamic>.from(e)).toList();
    final goalRuleMaps =
        rawGoalRuleMaps.map((e) => Map<String, dynamic>.from(e)).toList();

    if (importAsDuplicates) {
      BackupUtils.prepareForDuplicateImport(
        foodMaps: foodMaps,
        historyMaps: historyMaps,
      );
    }

    if (useFreshTimestamp) {
      BackupUtils.applyFreshTimestamps(
        foodMaps: foodMaps,
        historyMaps: historyMaps,
        goalRuleMaps: goalRuleMaps,
      );
    } else {
      BackupUtils.applyRestoreTimestamps(
        foodMaps: foodMaps,
        historyMaps: historyMaps,
        goalRuleMaps: goalRuleMaps,
      );
    }

    final sanitizedFoods = foodMaps.map(BackupUtils.sanitizeDepositoryFood).toList();
    final sanitizedHistory = historyMaps.map(BackupUtils.sanitizeConsumedHistory).toList();
    final sanitizedGoalRules = goalRuleMaps
        .map(BackupUtils.trySanitizeGoalRule)
        .whereType<CalorieGoalHistoryEntry>()
        .toList();
    final skippedGoalRules = goalRuleMaps.length - sanitizedGoalRules.length;

    final runInTransaction = ref.read(backupDatabaseTransactionProvider);
    await runInTransaction(() async {
      if (sanitizedFoods.isNotEmpty) {
        await depositoryFoodsDao.importDepositoryFoods(sanitizedFoods);
      }

      if (sanitizedHistory.isNotEmpty) {
        await consumedFoodHistoryDao.importConsumedFoods(sanitizedHistory);
      }

      if (sanitizedGoalRules.isNotEmpty) {
        await calorieGoalHistoryDao.importRules(sanitizedGoalRules);
      }
    });

    if (sanitizedGoalRules.isNotEmpty) {
      await ref.read(calorieGoalTimelineProvider.notifier).reloadFromDatabase();
    }

    bool restoredSettings = false;
    if (rawUserSettings != null) {
      await ref
          .read(userSettingsProvider.notifier)
          .restoreFromBackup(rawUserSettings);
      restoredSettings = true;
    }

    AppLogger.d(
      "BackupService: Successfully imported ${sanitizedFoods.length} foods, ${sanitizedHistory.length} history entries, & ${sanitizedGoalRules.length} goal rules (skippedGoals: $skippedGoalRules, duplicates: $importAsDuplicates, settings: $restoredSettings). Triggering sync...",
    );

    _triggerSync();

    return (
      importedFoods: sanitizedFoods.length,
      importedHistory: sanitizedHistory.length,
      importedGoalRules: sanitizedGoalRules.length,
      skippedGoalRules: skippedGoalRules,
      restoredUserSettings: restoredSettings,
    );
  }

  void _triggerSync() {
    if (Firebase.apps.isEmpty) return;
    try {
      ref.read(syncOrchestratorProvider).triggerSync();
    } catch (_) {
      // Safe no-op in headless test containers without WidgetsBinding
    }
  }
}
