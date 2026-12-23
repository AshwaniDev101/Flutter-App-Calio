import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/status_colors.dart';
import '../../../core/utils/logger.dart';
import '../data/backup_service.dart';
import '../data/backup_utils.dart';

enum _PreviewFilter {
  all,
  errors,
  warnings,
  foods,
  history,
  goals,
  settings,
}

class ImportPreviewOutcome {
  final int importedFoods;
  final int importedHistory;
  final int importedGoalRules;
  final int skippedGoalRules;
  final int removedByUser;
  final bool restoredUserSettings;

  const ImportPreviewOutcome({
    required this.importedFoods,
    required this.importedHistory,
    required this.importedGoalRules,
    required this.skippedGoalRules,
    required this.removedByUser,
    required this.restoredUserSettings,
  });

  String toSummaryMessage() {
    final parts = <String>[
      if (importedFoods > 0) '$importedFoods foods',
      if (importedHistory > 0) '$importedHistory history entries',
      if (importedGoalRules > 0) '$importedGoalRules goal rules',
      if (restoredUserSettings) 'user settings',
    ];
    final base = parts.isEmpty
        ? 'No records were restored.'
        : 'Successfully restored ${parts.join(', ')}!';
    final notes = <String>[
      if (removedByUser > 0) '$removedByUser removed in preview',
      if (skippedGoalRules > 0) '$skippedGoalRules invalid goal rules skipped',
    ];
    return notes.isEmpty ? base : '$base (${notes.join(', ')})';
  }
}

class ImportPreviewPage extends ConsumerStatefulWidget {
  final String fileName;
  final BackupPreviewResult previewResult;
  final ExistingBackupLookup existingLookup;

  const ImportPreviewPage({
    super.key,
    required this.fileName,
    required this.previewResult,
    required this.existingLookup,
  });

  @override
  ConsumerState<ImportPreviewPage> createState() => _ImportPreviewPageState();
}

class _ImportPreviewPageState extends ConsumerState<ImportPreviewPage> {
  final Set<String> _excludedIds = {};
  final TextEditingController _searchController = TextEditingController();
  bool _useFreshTimestamp = false;
  bool _importAsDuplicates = false;
  _PreviewFilter _selectedFilter = _PreviewFilter.all;
  String _searchQuery = '';
  bool _showOptions = false;
  bool _isImporting = false;
  String? _importError;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BackupPreviewItem> get _activeItems => widget.previewResult.items
      .where((item) => !_excludedIds.contains(item.id))
      .toList(growable: false);

  bool get _hasFileBlockingError =>
      widget.previewResult.fileIssues.any((issue) => issue.isError);

  void _excludeItem(BackupPreviewItem item) {
    setState(() {
      _excludedIds.add(item.id);
      _importError = null;
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text('Removed "${item.title}" from import.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              if (!mounted) return;
              setState(() {
                _excludedIds.remove(item.id);
              });
            },
          ),
        ),
      );
  }

  void _excludeAll(Set<String> ids, String label) {
    if (ids.isEmpty) return;
    final added = ids.where((id) => !_excludedIds.contains(id)).toList();
    if (added.isEmpty) return;
    setState(() {
      _excludedIds.addAll(added);
      _importError = null;
      if (_selectedFilter == _PreviewFilter.errors ||
          _selectedFilter == _PreviewFilter.warnings) {
        _selectedFilter = _PreviewFilter.all;
      }
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text('Removed ${added.length} $label from import.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              if (!mounted) return;
              setState(() {
                _excludedIds.removeAll(added);
              });
            },
          ),
        ),
      );
  }

  void _restoreAllRemoved() {
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() {
      _excludedIds.clear();
      _importError = null;
    });
  }

  Future<void> _confirmImport(
    List<BackupPreviewItem> activeItems,
    BackupPreviewValidationResult validation,
  ) async {
    if (_isImporting ||
        _hasFileBlockingError ||
        validation.hasBlockingErrors ||
        activeItems.isEmpty) {
      return;
    }

    setState(() {
      _isImporting = true;
      _importError = null;
    });

    try {
      final foodMaps = <Map<String, dynamic>>[];
      final historyMaps = <Map<String, dynamic>>[];
      final goalRuleMaps = <Map<String, dynamic>>[];
      Map<String, dynamic>? userSettingsMap;

      for (final item in activeItems) {
        if (!item.isParseable) continue;
        switch (item.kind) {
          case BackupItemKind.food:
            foodMaps.add(item.rawMap);
          case BackupItemKind.history:
            historyMaps.add(item.rawMap);
          case BackupItemKind.goalRule:
            goalRuleMaps.add(item.rawMap);
          case BackupItemKind.userSettings:
            userSettingsMap = item.rawMap;
        }
      }

      final result = await ref.read(backupServiceProvider).executeImport(
            rawGlobalFoodMaps: foodMaps,
            rawHistoryMaps: historyMaps,
            rawGoalRuleMaps: goalRuleMaps,
            rawUserSettings: userSettingsMap,
            useFreshTimestamp: _useFreshTimestamp,
            importAsDuplicates: _importAsDuplicates,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      Navigator.of(context).pop(
        ImportPreviewOutcome(
          importedFoods: result.importedFoods,
          importedHistory: result.importedHistory,
          importedGoalRules: result.importedGoalRules,
          skippedGoalRules: result.skippedGoalRules,
          removedByUser: _excludedIds.length,
          restoredUserSettings: result.restoredUserSettings,
        ),
      );
    } catch (e, st) {
      AppLogger.e('ImportPreviewPage: Failed to import backup', error: e, stack: st);
      if (!mounted) return;
      setState(() {
        _isImporting = false;
        _importError = 'Import failed: $e';
      });
    }
  }

  List<BackupPreviewItem> _applyFilter(
    List<BackupPreviewItem> activeItems,
    BackupPreviewValidationResult validation,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    return activeItems.where((item) {
      final matchesFilter = switch (_selectedFilter) {
        _PreviewFilter.all => true,
        _PreviewFilter.errors => validation.hasError(item.id),
        _PreviewFilter.warnings => validation.hasWarning(item.id),
        _PreviewFilter.foods => item.kind == BackupItemKind.food,
        _PreviewFilter.history => item.kind == BackupItemKind.history,
        _PreviewFilter.goals => item.kind == BackupItemKind.goalRule,
        _PreviewFilter.settings => item.kind == BackupItemKind.userSettings,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      if (item.title.toLowerCase().contains(query)) return true;
      if (item.subtitle.toLowerCase().contains(query)) return true;
      final itemIssues = validation.issuesFor(item.id);
      return itemIssues.any((i) => i.message.toLowerCase().contains(query));
    }).toList(growable: false);
  }

  IconData _iconForKind(BackupItemKind kind) {
    return switch (kind) {
      BackupItemKind.food => Icons.restaurant_menu_rounded,
      BackupItemKind.history => Icons.history_rounded,
      BackupItemKind.goalRule => Icons.track_changes_rounded,
      BackupItemKind.userSettings => Icons.settings_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeItems = _activeItems;
    final validation = BackupPreviewValidator.validate(
      activeItems: activeItems,
      existing: widget.existingLookup,
      importAsDuplicates: _importAsDuplicates,
    );

    final foodsCount =
        activeItems.where((i) => i.kind == BackupItemKind.food).length;
    final historyCount =
        activeItems.where((i) => i.kind == BackupItemKind.history).length;
    final goalsCount =
        activeItems.where((i) => i.kind == BackupItemKind.goalRule).length;
    final settingsCount =
        activeItems.where((i) => i.kind == BackupItemKind.userSettings).length;
    final errorCount = validation.errorItemIds.length;
    final warningCount = validation.warningItemIds.length;

    final filteredItems = _applyFilter(activeItems, validation);
    final isBlocked =
        _hasFileBlockingError || validation.hasBlockingErrors || activeItems.isEmpty;

    final buttonLabel = _isImporting
        ? 'Importing...'
        : _hasFileBlockingError
            ? 'Fix backup file to import'
            : errorCount > 0
                ? 'Resolve $errorCount ${errorCount == 1 ? 'error' : 'errors'} to import'
                : activeItems.isEmpty
                    ? 'No items selected'
                    : 'Import ${activeItems.length} ${activeItems.length == 1 ? 'item' : 'items'}';

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Preview Import'),
            Text(
              widget.fileName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          if (_excludedIds.isNotEmpty)
            TextButton.icon(
              onPressed: _isImporting ? null : _restoreAllRemoved,
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: Text('Restore (${_excludedIds.length})'),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              // FILE-LEVEL ISSUES
              if (widget.previewResult.fileIssues.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _FileIssuesBanner(issues: widget.previewResult.fileIssues),
                ),

              // SUMMARY BAR
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: _SummaryBar(
                  totalActive: activeItems.length,
                  errorItemCount: errorCount,
                  warningItemCount: warningCount,
                  onRemoveErrors: errorCount > 0 && !_isImporting
                      ? () => _excludeAll(
                            validation.errorItemIds,
                            errorCount == 1 ? 'item with errors' : 'items with errors',
                          )
                      : null,
                  onRemoveWarnings: warningCount > 0 && !_isImporting
                      ? () => _excludeAll(
                            validation.warningItemIds,
                            warningCount == 1 ? 'flagged item' : 'flagged items',
                          )
                      : null,
                ),
              ),

              // SEARCH BAR
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search items or issue messages...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
              ),

              // FILTER CHIPS
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    _buildFilterChip(
                      _PreviewFilter.all,
                      'All (${activeItems.length})',
                    ),
                    if (errorCount > 0 || _selectedFilter == _PreviewFilter.errors)
                      _buildFilterChip(
                        _PreviewFilter.errors,
                        'Errors ($errorCount)',
                        isError: true,
                      ),
                    if (warningCount > 0 || _selectedFilter == _PreviewFilter.warnings)
                      _buildFilterChip(
                        _PreviewFilter.warnings,
                        'Warnings ($warningCount)',
                        isWarning: true,
                      ),
                    if (foodsCount > 0 || _selectedFilter == _PreviewFilter.foods)
                      _buildFilterChip(
                        _PreviewFilter.foods,
                        'Foods ($foodsCount)',
                      ),
                    if (historyCount > 0 || _selectedFilter == _PreviewFilter.history)
                      _buildFilterChip(
                        _PreviewFilter.history,
                        'History ($historyCount)',
                      ),
                    if (goalsCount > 0 || _selectedFilter == _PreviewFilter.goals)
                      _buildFilterChip(
                        _PreviewFilter.goals,
                        'Goals ($goalsCount)',
                      ),
                    if (settingsCount > 0 || _selectedFilter == _PreviewFilter.settings)
                      _buildFilterChip(
                        _PreviewFilter.settings,
                        'Settings ($settingsCount)',
                      ),
                  ],
                ),
              ),

              if (_importError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _importError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

              // ITEMS LIST
              Expanded(
                child: filteredItems.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            activeItems.isEmpty
                                ? 'All items have been removed from this import.'
                                : 'No items match the current filter.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: filteredItems.length,
                        itemBuilder: (context, index) {
                          final item = filteredItems[index];
                          final issues = validation.issuesFor(item.id);
                          final hasError = validation.hasError(item.id);
                          final hasWarning = validation.hasWarning(item.id);
                          final statusColors = AppStatusColors.of(context);
                          final borderColor = hasError
                              ? theme.colorScheme.error.withValues(alpha: 0.7)
                              : hasWarning
                                  ? statusColors.warning.withValues(alpha: 0.7)
                                  : theme.colorScheme.outlineVariant
                                      .withValues(alpha: 0.6);

                          return Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: borderColor,
                                width: hasError ? 1.4 : 1.0,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: hasError
                                            ? theme.colorScheme.errorContainer
                                            : hasWarning
                                                ? statusColors.warningContainer
                                                : theme.colorScheme
                                                    .surfaceContainerHighest,
                                        child: Icon(
                                          hasError && !item.isParseable
                                              ? Icons.error_outline_rounded
                                              : _iconForKind(item.kind),
                                          size: 18,
                                          color: hasError
                                              ? theme.colorScheme.error
                                              : hasWarning
                                                  ? statusColors.onWarningContainer
                                                  : theme.colorScheme.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              item.subtitle,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Remove from import',
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                        ),
                                        color: hasError
                                            ? theme.colorScheme.error
                                            : theme.colorScheme.onSurfaceVariant,
                                        onPressed: _isImporting
                                            ? null
                                            : () => _excludeItem(item),
                                      ),
                                    ],
                                  ),
                                  if (issues.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: issues
                                          .map((issue) => _IssuePill(issue: issue))
                                          .toList(growable: false),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // BOTTOM OPTIONS + ACTION BAR
              Material(
                color: theme.colorScheme.surface,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () =>
                                setState(() => _showOptions = !_showOptions),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 4,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 18,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Import options',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  const Spacer(),
                                  if (_importAsDuplicates || _useFreshTimestamp)
                                    Text(
                                      [
                                        if (_importAsDuplicates) 'Duplicates',
                                        if (_useFreshTimestamp) 'Fresh dates',
                                      ].join(' • '),
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    _showOptions
                                        ? Icons.expand_more_rounded
                                        : Icons.expand_less_rounded,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_showOptions) ...[
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Import as new copies (Duplicate)'),
                              subtitle: const Text(
                                'Generates new IDs for foods and history. Goal rules and settings still overwrite existing ones.',
                              ),
                              value: _importAsDuplicates,
                              onChanged: _isImporting
                                  ? null
                                  : (val) => setState(
                                        () => _importAsDuplicates = val ?? false,
                                      ),
                            ),
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Fresh timestamp (move dates to today)'),
                              subtitle: const Text(
                                'Warning: moves all meal dates (consumedAt) and creation dates to today, preserving order. Sync timestamps are always refreshed on restore.',
                              ),
                              value: _useFreshTimestamp,
                              onChanged: _isImporting
                                  ? null
                                  : (val) => setState(
                                        () => _useFreshTimestamp = val ?? false,
                                      ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          const SizedBox(height: 6),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: FilledButton.icon(
                              onPressed: (_isImporting || isBlocked)
                                  ? null
                                  : () => _confirmImport(activeItems, validation),
                              icon: _isImporting
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: theme.colorScheme.onPrimary,
                                      ),
                                    )
                                  : Icon(
                                      isBlocked
                                          ? Icons.block_rounded
                                          : Icons.restore_rounded,
                                    ),
                              label: Text(
                                buttonLabel,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildFilterChip(
    _PreviewFilter filter,
    String label, {
    bool isError = false,
    bool isWarning = false,
  }) {
    final theme = Theme.of(context);
    final statusColors = AppStatusColors.of(context);
    final selected = _selectedFilter == filter;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: selected,
        label: Text(label),
        selectedColor: isError
            ? theme.colorScheme.errorContainer
            : isWarning
                ? statusColors.warningContainer
                : null,
        labelStyle: TextStyle(
          color: isError && selected
              ? theme.colorScheme.onErrorContainer
              : isWarning && selected
                  ? statusColors.onWarningContainer
                  : null,
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
        onSelected: (_) => setState(() => _selectedFilter = filter),
      ),
    );
  }
}

class _FileIssuesBanner extends StatelessWidget {
  final List<BackupIssue> issues;

  const _FileIssuesBanner({required this.issues});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColors = AppStatusColors.of(context);
    final hasError = issues.any((i) => i.isError);
    final bg = hasError
        ? theme.colorScheme.errorContainer
        : statusColors.warningContainer;
    final fg = hasError
        ? theme.colorScheme.onErrorContainer
        : statusColors.onWarningContainer;
    final border = hasError
        ? theme.colorScheme.error
        : statusColors.warning;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final issue in issues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    issue.isError
                        ? Icons.error_outline_rounded
                        : Icons.warning_amber_rounded,
                    size: 16,
                    color: fg,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      issue.message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final int totalActive;
  final int errorItemCount;
  final int warningItemCount;
  final VoidCallback? onRemoveErrors;
  final VoidCallback? onRemoveWarnings;

  const _SummaryBar({
    required this.totalActive,
    required this.errorItemCount,
    required this.warningItemCount,
    this.onRemoveErrors,
    this.onRemoveWarnings,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColors = AppStatusColors.of(context);
    final readyColor = errorItemCount > 0
        ? theme.colorScheme.error
        : warningItemCount > 0
            ? statusColors.warning
            : statusColors.success;

    final statusText = errorItemCount > 0
        ? '$errorItemCount blocking ${errorItemCount == 1 ? 'error' : 'errors'} — remove or fix file before importing'
        : warningItemCount > 0
            ? '$warningItemCount ${warningItemCount == 1 ? 'warning' : 'warnings'} to review across $totalActive items'
            : 'All $totalActive items look clean and ready to import';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: readyColor.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                errorItemCount > 0
                    ? Icons.error_outline_rounded
                    : warningItemCount > 0
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline_rounded,
                size: 18,
                color: readyColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (onRemoveErrors != null || onRemoveWarnings != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (onRemoveErrors != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: theme.colorScheme.error,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: onRemoveErrors,
                    icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                    label: Text('Remove errors ($errorItemCount)'),
                  ),
                if (onRemoveWarnings != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: statusColors.warning,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: onRemoveWarnings,
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: Text('Remove warnings ($warningItemCount)'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _IssuePill extends StatelessWidget {
  final BackupIssue issue;

  const _IssuePill({required this.issue});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColors = AppStatusColors.of(context);
    final isError = issue.isError;
    final bg = isError
        ? theme.colorScheme.errorContainer.withValues(alpha: 0.85)
        : statusColors.warningContainer;
    final fg = isError
        ? theme.colorScheme.onErrorContainer
        : statusColors.onWarningContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              issue.message,
              style: theme.textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
