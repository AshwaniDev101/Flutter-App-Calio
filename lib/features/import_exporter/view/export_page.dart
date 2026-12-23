import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/status_colors.dart';
import '../../../core/utils/logger.dart';
import '../../../database/drift/calorie_goal_history/calorie_goal_history_dao.dart';
import '../../../database/drift/consumed_food_history/consumed_food_history_dao.dart';
import '../../../database/drift/depository_foods/depository_foods_dao.dart';
import '../../../database/drift/local_database.dart';
import '../data/backup_service.dart';

class ExportPage extends ConsumerStatefulWidget {
  const ExportPage({super.key});

  @override
  ConsumerState<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends ConsumerState<ExportPage> {
  ExportFormat _selectedFormat = ExportFormat.json;
  ExportScope _selectedScope = ExportScope.all;
  bool _isExporting = false;
  late Future<List<Object>> _summaryFuture;

  @override
  void initState() {
    super.initState();
    _summaryFuture = _loadSummaryCounts();
  }

  Future<List<Object>> _loadSummaryCounts() {
    final foodsDao = ref.read(depositoryFoodsDaoProvider);
    final historyDao = ref.read(consumedFoodHistoryDaoProvider);
    final goalDao = ref.read(calorieGoalHistoryDaoProvider);
    return Future.wait([
      foodsDao.getAllDepositoryFoods(),
      historyDao.getAllConsumedFoods(),
      goalDao.getAllRules(),
    ]);
  }

  String _formatExportSummary({
    required int foodsCount,
    required int historyCount,
    required int goalRulesCount,
    required bool includesUserSettings,
  }) {
    final parts = <String>[];
    if (_selectedScope != ExportScope.historyOnly) {
      parts.add('$foodsCount foods');
    }
    if (_selectedScope != ExportScope.foodsOnly) {
      parts.add('$historyCount history entries');
    }
    if (_selectedFormat == ExportFormat.json &&
        _selectedScope == ExportScope.all &&
        goalRulesCount > 0) {
      parts.add('$goalRulesCount goal rules');
    }
    if (includesUserSettings) {
      parts.add('user settings');
    }
    return '${parts.join(', ')} will be exported.';
  }

  String _formatSuccessMessage({
    required int foodsCount,
    required int historyCount,
    required int goalRulesCount,
    required bool hasUserSettings,
  }) {
    final parts = <String>[];
    if (_selectedScope != ExportScope.historyOnly) {
      parts.add('$foodsCount foods');
    }
    if (_selectedScope != ExportScope.foodsOnly) {
      parts.add('$historyCount history entries');
    }
    if (goalRulesCount > 0) {
      parts.add('$goalRulesCount goal rules');
    }
    if (hasUserSettings) {
      parts.add('settings');
    }
    return 'Exported ${parts.join(', ')} successfully!';
  }

  Future<void> _exportData() async {
    setState(() {
      _isExporting = true;
    });

    try {
      final backupService = ref.read(backupServiceProvider);
      final result = await backupService.generateBackup(
        format: _selectedFormat,
        scope: _selectedScope,
      );

      if (result.content.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No data available to export based on selected scope.'),
            ),
          );
        }
        return;
      }

      final payloadText =
          result.extension == 'csv' ? '\uFEFF${result.content}' : result.content;
      final fileBytes = Uint8List.fromList(utf8.encode(payloadText));
      final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final defaultFileName = 'calio_backup_$dateStr.${result.extension}';

      final Uri? outputFile = await FilePicker.saveFile(
        dialogTitle: 'Save Backup File',
        fileName: defaultFileName,
        bytes: fileBytes,
      );

      if (outputFile == null) {
        AppLogger.d('ExportPage: Export canceled by user');
        return;
      }

      AppLogger.d(
        'ExportPage: Exported ${result.foodsCount} foods, ${result.historyCount} history items, and ${result.goalRulesCount} goal rules to $outputFile',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _formatSuccessMessage(
                foodsCount: result.foodsCount,
                historyCount: result.historyCount,
                goalRulesCount: result.goalRulesCount,
                hasUserSettings: result.hasUserSettings,
              ),
            ),
            backgroundColor: AppStatusColors.of(context).success,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('ExportPage: Failed to export backup', error: e, stack: st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export backup: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCsv = _selectedFormat == ExportFormat.csv;

    if (_isExporting) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Generating backup file...'),
          ],
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 750),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          children: [
            // TITLE & HEADER
            Text(
              'Export Backup',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Export your food catalog and consumed meal history into a backup file. Choose JSON for full structural backup or CSV for spreadsheet viewing.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),

            // 1. SELECT SCOPE
            Text(
              '1. Select Export Scope',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SegmentedButton<ExportScope>(
              segments: [
                ButtonSegment<ExportScope>(
                  value: ExportScope.all,
                  label: const Text('All Data'),
                  icon: const Icon(Icons.dataset_rounded),
                  enabled: !isCsv,
                ),
                const ButtonSegment<ExportScope>(
                  value: ExportScope.foodsOnly,
                  label: Text('Food List Only'),
                  icon: Icon(Icons.restaurant_menu_rounded),
                ),
                const ButtonSegment<ExportScope>(
                  value: ExportScope.historyOnly,
                  label: Text('History Only'),
                  icon: Icon(Icons.history_rounded),
                ),
              ],
              selected: {_selectedScope},
              onSelectionChanged: (newSelection) {
                setState(() {
                  _selectedScope = newSelection.first;
                });
              },
            ),
            if (isCsv) ...[
              const SizedBox(height: 8),
              Text(
                'CSV exports one table at a time (Food List Only or History Only). Use JSON for All Data including goal history and settings.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 28),

            // 2. SELECT FORMAT
            Text(
              '2. Select Export Format',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: RadioGroup<ExportFormat>(
                groupValue: _selectedFormat,
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedFormat = val;
                      if (_selectedFormat == ExportFormat.csv &&
                          _selectedScope == ExportScope.all) {
                        _selectedScope = ExportScope.foodsOnly;
                      }
                    });
                  }
                },
                child: const Column(
                  children: [
                    RadioListTile<ExportFormat>(
                      title: Text('JSON (.json)', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Full structural backup containing foods catalog, consumed history logs, goal rules, settings, and metadata. Recommended.'),
                      value: ExportFormat.json,
                    ),
                    Divider(height: 1),
                    RadioListTile<ExportFormat>(
                      title: Text('CSV (.csv)', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Tabular format containing Food List Only or History Only. Best for opening in Excel or Google Sheets.'),
                      value: ExportFormat.csv,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),

            // 3. EXPORT SUMMARY CARD
            FutureBuilder<List<Object>>(
              future: _summaryFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const SizedBox.shrink();
                }

                final allFoods = snapshot.data![0] as List<DepositoryFood>;
                final allHistory = snapshot.data![1] as List<ConsumedFoodHistoryEntry>;
                final allGoalRules = snapshot.data![2] as List<CalorieGoalHistoryEntry>;

                final activeFoods = _selectedScope == ExportScope.historyOnly
                    ? <DepositoryFood>[]
                    : allFoods.where((f) => f.deletedAt == null && !f.isHardDeleted).toList();

                final activeHistory = _selectedScope == ExportScope.foodsOnly
                    ? <ConsumedFoodHistoryEntry>[]
                    : allHistory.where((h) => h.deletedAt == null && !h.isHardDeleted).toList();

                final goalRulesCount =
                    (_selectedFormat == ExportFormat.json && _selectedScope == ExportScope.all)
                        ? allGoalRules.length
                        : 0;
                final includesUserSettings =
                    _selectedFormat == ExportFormat.json && _selectedScope == ExportScope.all;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.analytics_outlined, color: theme.colorScheme.primary, size: 32),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Export Summary',
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatExportSummary(
                                foodsCount: activeFoods.length,
                                historyCount: activeHistory.length,
                                goalRulesCount: goalRulesCount,
                                includesUserSettings: includesUserSettings,
                              ),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 36),

            // EXPORT BUTTON
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _exportData,
                icon: const Icon(Icons.download_rounded),
                label: Text(
                  'Generate Export File',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
