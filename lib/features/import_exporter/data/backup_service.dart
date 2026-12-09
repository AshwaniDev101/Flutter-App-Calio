import 'dart:convert';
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
  Future<({String content, String extension, int foodsCount, int historyCount})> generateBackup({
    required ExportFormat format,
    required ExportScope scope,
  }) async {
    final allFoods = await depositoryFoodsDao.getAllDepositoryFoods();
    final allHistory = await consumedFoodHistoryDao.getAllConsumedFoods();
    final allGoalRules = scope == ExportScope.foodsOnly
        ? <CalorieGoalHistoryEntry>[]
        : await calorieGoalHistoryDao.getAllRules();

    final foodsToExport = scope == ExportScope.historyOnly
        ? <DepositoryFood>[]
        : allFoods.where((f) => f.deletedAt == null && !f.isHardDeleted).toList();

    final historyToExport = scope == ExportScope.foodsOnly
        ? <ConsumedFoodHistoryEntry>[]
        : allHistory.where((h) => h.deletedAt == null && !h.isHardDeleted).toList();

    final userSettings = ref.read(userSettingsProvider);
    final includeUserSettings =
        format == ExportFormat.json && scope == ExportScope.all;

    if (foodsToExport.isEmpty &&
        historyToExport.isEmpty &&
        allGoalRules.isEmpty &&
        !(includeUserSettings && userSettings.updateCounter > 0)) {
      return (content: '', extension: '', foodsCount: 0, historyCount: 0);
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
          'calories',
          'weight',
          'version',
          'createdAt',
          'updatedAt',
        ];
        final List<Map<String, dynamic>> rows = foodsToExport.map((f) => f.toJson()).toList();
        fileContent = BackupUtils.encodeCsv(headers, rows);
      } else {
        final List<String> headers = [
          'uuid',
          'globalFoodId',
          'name',
          'calories',
          'weight',
          'quantity',
          'consumedAt',
          'version',
          'createdAt',
          'updatedAt',
        ];
        final List<Map<String, dynamic>> rows = historyToExport.map((h) => h.toJson()).toList();
        fileContent = BackupUtils.encodeCsv(headers, rows);
      }
      extension = 'csv';
    }

    final resultPayload = (
      content: fileContent,
      extension: extension,
      foodsCount: foodsToExport.length,
      historyCount: historyToExport.length,
    );

    AppLogger.d("BackupService: Generated $extension backup (scope: ${scope.name}) containing ${foodsToExport.length} foods and ${historyToExport.length} history entries.");
    return resultPayload;
  }

  /// Executes database insertion/upsert for raw imported maps
  Future<({int importedFoods, int importedHistory})> executeImport({
    required List<Map<String, dynamic>> rawGlobalFoodMaps,
    required List<Map<String, dynamic>> rawHistoryMaps,
    List<Map<String, dynamic>> rawGoalRuleMaps = const [],
    Map<String, dynamic>? rawUserSettings,
    required bool useFreshTimestamp,
    required bool importAsDuplicates,
  }) async {
    final foodMaps = List<Map<String, dynamic>>.from(rawGlobalFoodMaps);
    final historyMaps = List<Map<String, dynamic>>.from(rawHistoryMaps);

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
    final sanitizedGoalRules =
        rawGoalRuleMaps.map(BackupUtils.sanitizeGoalRule).toList();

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

    if (rawUserSettings != null) {
      await ref
          .read(userSettingsProvider.notifier)
          .restoreFromBackup(rawUserSettings);
    }

    AppLogger.d("BackupService: Successfully imported ${sanitizedFoods.length} foods, ${sanitizedHistory.length} history entries, & ${sanitizedGoalRules.length} goal rules (duplicates: $importAsDuplicates). Triggering sync...");

    ref.read(syncOrchestratorProvider).triggerSync();

    return (
      importedFoods: sanitizedFoods.length,
      importedHistory: sanitizedHistory.length,
    );
  }
}
