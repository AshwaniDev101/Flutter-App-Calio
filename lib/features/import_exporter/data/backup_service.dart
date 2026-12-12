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

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref);
});

class BackupService {
  final Ref ref;

  BackupService(this.ref);

  DepositoryFoodsDao get depositoryFoodsDao => ref.read(depositoryFoodsDaoProvider);
  ConsumedFoodHistoryDao get consumedFoodHistoryDao => ref.read(consumedFoodHistoryDaoProvider);
  CalorieGoalHistoryDao get calorieGoalHistoryDao => ref.read(calorieGoalHistoryDaoProvider);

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
    final allGoalRules = (format == ExportFormat.json && scope != ExportScope.foodsOnly)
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
        'version': 1,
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

  /// Executes database insertion/upsert for raw imported maps
  Future<({
    int importedFoods,
    int importedHistory,
    int importedGoalRules,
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
      );
    }

    final sanitizedFoods = foodMaps.map(BackupUtils.sanitizeDepositoryFood).toList();
    final sanitizedHistory = historyMaps.map(BackupUtils.sanitizeConsumedHistory).toList();
    final sanitizedGoalRules = rawGoalRuleMaps
        .map(BackupUtils.trySanitizeGoalRule)
        .whereType<CalorieGoalHistoryEntry>()
        .toList();

    if (sanitizedFoods.isNotEmpty) {
      await depositoryFoodsDao.importDepositoryFoods(sanitizedFoods);
    }

    if (sanitizedHistory.isNotEmpty) {
      await consumedFoodHistoryDao.importConsumedFoods(sanitizedHistory);
    }

    if (sanitizedGoalRules.isNotEmpty) {
      await calorieGoalHistoryDao.importRules(sanitizedGoalRules);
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
      "BackupService: Successfully imported ${sanitizedFoods.length} foods, ${sanitizedHistory.length} history entries, & ${sanitizedGoalRules.length} goal rules (duplicates: $importAsDuplicates, settings: $restoredSettings). Triggering sync...",
    );

    _triggerSync();

    return (
      importedFoods: sanitizedFoods.length,
      importedHistory: sanitizedHistory.length,
      importedGoalRules: sanitizedGoalRules.length,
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
