import 'package:flutter/foundation.dart';

enum BackupIssueSeverity { error, warning }

enum BackupItemKind { food, history, goalRule, userSettings }

@immutable
class BackupIssue {
  final BackupIssueSeverity severity;
  final String message;
  final String? field;

  const BackupIssue({
    required this.severity,
    required this.message,
    this.field,
  });

  bool get isError => severity == BackupIssueSeverity.error;
  bool get isWarning => severity == BackupIssueSeverity.warning;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BackupIssue &&
        other.severity == severity &&
        other.message == message &&
        other.field == field;
  }

  @override
  int get hashCode => Object.hash(severity, message, field);
}

@immutable
class BackupPreviewItem {
  final String id;
  final BackupItemKind kind;
  final int sourceIndex;
  final Map<String, dynamic> rawMap;
  final bool isParseable;
  final String title;
  final String subtitle;
  final String? uuid;
  final String? normalizedName;
  final String? effectiveDate;
  final DateTime? consumedAt;
  final double? calories;
  final double? measurementValue;
  final double? quantity;
  final bool isSoftDeleted;
  final List<BackupIssue> staticIssues;

  const BackupPreviewItem({
    required this.id,
    required this.kind,
    required this.sourceIndex,
    required this.rawMap,
    this.isParseable = true,
    required this.title,
    required this.subtitle,
    this.uuid,
    this.normalizedName,
    this.effectiveDate,
    this.consumedAt,
    this.calories,
    this.measurementValue,
    this.quantity,
    this.isSoftDeleted = false,
    this.staticIssues = const [],
  });

  /// Canonical signature used to spot likely exact duplicate meal entries.
  String? get historyDuplicateSignature {
    if (kind != BackupItemKind.history ||
        !isParseable ||
        normalizedName == null ||
        consumedAt == null) {
      return null;
    }
    final utc = consumedAt!.toUtc();
    final dayKey =
        '${utc.year}-${utc.month.toString().padLeft(2, '0')}-${utc.day.toString().padLeft(2, '0')}';
    final cal = (calories ?? 0.0).toStringAsFixed(2);
    final mv = (measurementValue ?? 0.0).toStringAsFixed(2);
    final qty = (quantity ?? 1.0).toStringAsFixed(2);
    return '$normalizedName|$cal|$mv|$qty|$dayKey';
  }
}

/// Snapshot of existing local database identifiers used for duplicate/overwrite checks.
@immutable
class ExistingBackupLookup {
  final Set<String> foodUuids;
  final Map<String, List<String>> foodCaloriesByNormalizedName;
  final Set<String> historyUuids;
  final Set<String> historySignatures;
  final Set<String> goalEffectiveDates;

  const ExistingBackupLookup({
    this.foodUuids = const {},
    this.foodCaloriesByNormalizedName = const {},
    this.historyUuids = const {},
    this.historySignatures = const {},
    this.goalEffectiveDates = const {},
  });

  static const empty = ExistingBackupLookup();
}

@immutable
class BackupPreviewValidationResult {
  final Map<String, List<BackupIssue>> issuesByItemId;
  final Set<String> errorItemIds;
  final Set<String> warningItemIds;
  final int totalErrors;
  final int totalWarnings;

  const BackupPreviewValidationResult({
    required this.issuesByItemId,
    required this.errorItemIds,
    required this.warningItemIds,
    required this.totalErrors,
    required this.totalWarnings,
  });

  bool get hasBlockingErrors => errorItemIds.isNotEmpty;

  List<BackupIssue> issuesFor(String itemId) =>
      issuesByItemId[itemId] ?? const [];

  bool hasError(String itemId) => errorItemIds.contains(itemId);
  bool hasWarning(String itemId) => warningItemIds.contains(itemId);
}

class BackupPreviewValidator {
  const BackupPreviewValidator._();

  static String formatHistorySignature({
    required String name,
    required double calories,
    required double measurementValue,
    required double quantity,
    required DateTime consumedAt,
  }) {
    final normalizedName = name.trim().toLowerCase();
    final utc = consumedAt.toUtc();
    final dayKey =
        '${utc.year}-${utc.month.toString().padLeft(2, '0')}-${utc.day.toString().padLeft(2, '0')}';
    return '$normalizedName|${calories.toStringAsFixed(2)}|${measurementValue.toStringAsFixed(2)}|${quantity.toStringAsFixed(2)}|$dayKey';
  }

  /// Dynamically computes blocking errors and warnings across [activeItems],
  /// accounting for removals, within-file collisions, and [existing] DB data.
  static BackupPreviewValidationResult validate({
    required List<BackupPreviewItem> activeItems,
    required ExistingBackupLookup existing,
    required bool importAsDuplicates,
  }) {
    final foodUuidCounts = <String, int>{};
    final historyUuidCounts = <String, int>{};
    final goalDateCounts = <String, int>{};
    final foodNameCounts = <String, int>{};
    final historySigCounts = <String, int>{};

    for (final item in activeItems) {
      if (!item.isParseable) continue;
      switch (item.kind) {
        case BackupItemKind.food:
          if (item.uuid != null && item.uuid!.isNotEmpty) {
            foodUuidCounts[item.uuid!] = (foodUuidCounts[item.uuid!] ?? 0) + 1;
          }
          if (item.normalizedName != null && item.normalizedName!.isNotEmpty) {
            foodNameCounts[item.normalizedName!] =
                (foodNameCounts[item.normalizedName!] ?? 0) + 1;
          }
        case BackupItemKind.history:
          if (item.uuid != null && item.uuid!.isNotEmpty) {
            historyUuidCounts[item.uuid!] =
                (historyUuidCounts[item.uuid!] ?? 0) + 1;
          }
          final sig = item.historyDuplicateSignature;
          if (sig != null) {
            historySigCounts[sig] = (historySigCounts[sig] ?? 0) + 1;
          }
        case BackupItemKind.goalRule:
          if (item.effectiveDate != null && item.effectiveDate!.isNotEmpty) {
            goalDateCounts[item.effectiveDate!] =
                (goalDateCounts[item.effectiveDate!] ?? 0) + 1;
          }
        case BackupItemKind.userSettings:
          break;
      }
    }

    final issuesByItemId = <String, List<BackupIssue>>{};
    final errorItemIds = <String>{};
    final warningItemIds = <String>{};
    int totalErrors = 0;
    int totalWarnings = 0;

    for (final item in activeItems) {
      final issues = <BackupIssue>[...item.staticIssues];

      if (item.isParseable) {
        switch (item.kind) {
          case BackupItemKind.food:
            final uuid = item.uuid;
            if (uuid != null && (foodUuidCounts[uuid] ?? 0) > 1) {
              issues.add(
                BackupIssue(
                  severity: BackupIssueSeverity.error,
                  field: 'uuid',
                  message:
                      'Duplicate food ID "$uuid" in backup file. Remove extra copy or fix file.',
                ),
              );
            } else if (!importAsDuplicates &&
                uuid != null &&
                existing.foodUuids.contains(uuid)) {
              issues.add(
                const BackupIssue(
                  severity: BackupIssueSeverity.warning,
                  field: 'uuid',
                  message: 'Already in food catalog — will overwrite existing item.',
                ),
              );
            }

            final normName = item.normalizedName;
            if (normName != null && normName.isNotEmpty) {
              if ((foodNameCounts[normName] ?? 0) > 1) {
                issues.add(
                  BackupIssue(
                    severity: BackupIssueSeverity.warning,
                    field: 'name',
                    message:
                        'Duplicate food name "${item.title}" inside backup file.',
                  ),
                );
              }
              final existingCals = existing.foodCaloriesByNormalizedName[normName];
              final isSameExistingUuid = !importAsDuplicates &&
                  uuid != null &&
                  existing.foodUuids.contains(uuid);
              if (existingCals != null &&
                  existingCals.isNotEmpty &&
                  !isSameExistingUuid) {
                issues.add(
                  BackupIssue(
                    severity: BackupIssueSeverity.warning,
                    field: 'name',
                    message:
                        'Same name as existing catalog item (${existingCals.join(", ")} kcal).',
                  ),
                );
              }
            }

          case BackupItemKind.history:
            final uuid = item.uuid;
            if (uuid != null && (historyUuidCounts[uuid] ?? 0) > 1) {
              issues.add(
                BackupIssue(
                  severity: BackupIssueSeverity.error,
                  field: 'uuid',
                  message:
                      'Duplicate history ID "$uuid" in backup file. Remove extra copy or fix file.',
                ),
              );
            } else if (!importAsDuplicates &&
                uuid != null &&
                existing.historyUuids.contains(uuid)) {
              issues.add(
                const BackupIssue(
                  severity: BackupIssueSeverity.warning,
                  field: 'uuid',
                  message: 'Already in meal history — will overwrite existing entry.',
                ),
              );
            }

            final sig = item.historyDuplicateSignature;
            if (sig != null) {
              if ((historySigCounts[sig] ?? 0) > 1) {
                issues.add(
                  const BackupIssue(
                    severity: BackupIssueSeverity.warning,
                    field: 'duplicate',
                    message: 'Possible duplicate meal entry inside backup file.',
                  ),
                );
              }
              final isSameExistingUuid = !importAsDuplicates &&
                  uuid != null &&
                  existing.historyUuids.contains(uuid);
              if (!isSameExistingUuid &&
                  existing.historySignatures.contains(sig)) {
                issues.add(
                  const BackupIssue(
                    severity: BackupIssueSeverity.warning,
                    field: 'duplicate',
                    message: 'Matches an existing meal entry on the same day.',
                  ),
                );
              }
            }

          case BackupItemKind.goalRule:
            final date = item.effectiveDate;
            if (date != null && (goalDateCounts[date] ?? 0) > 1) {
              issues.add(
                BackupIssue(
                  severity: BackupIssueSeverity.error,
                  field: 'effectiveDate',
                  message:
                      'Duplicate goal rule for "$date" in backup file. Remove one or fix file.',
                ),
              );
            } else if (date != null && existing.goalEffectiveDates.contains(date)) {
              issues.add(
                BackupIssue(
                  severity: BackupIssueSeverity.warning,
                  field: 'effectiveDate',
                  message: importAsDuplicates
                      ? 'Goal rule for "$date" already exists — duplicate mode still overwrites goal rules.'
                      : 'Goal rule for "$date" already exists — will overwrite.',
                ),
              );
            }

          case BackupItemKind.userSettings:
            if (importAsDuplicates) {
              issues.add(
                const BackupIssue(
                  severity: BackupIssueSeverity.warning,
                  field: 'userSettings',
                  message:
                      'Duplicate mode does not copy settings — this will overwrite your current profile.',
                ),
              );
            }
        }
      }

      if (issues.isNotEmpty) {
        issuesByItemId[item.id] = issues;
        bool itemHasError = false;
        bool itemHasWarning = false;
        for (final issue in issues) {
          if (issue.isError) {
            totalErrors++;
            itemHasError = true;
          } else {
            totalWarnings++;
            itemHasWarning = true;
          }
        }
        if (itemHasError) errorItemIds.add(item.id);
        if (itemHasWarning) warningItemIds.add(item.id);
      }
    }

    return BackupPreviewValidationResult(
      issuesByItemId: issuesByItemId,
      errorItemIds: errorItemIds,
      warningItemIds: warningItemIds,
      totalErrors: totalErrors,
      totalWarnings: totalWarnings,
    );
  }
}
