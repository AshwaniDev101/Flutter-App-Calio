import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/logger.dart';
import '../../../database/drift/local_database.dart';
import 'backup_preview_models.dart';

export 'backup_preview_models.dart';

class BackupPreviewResult {
  final int globalFoodsCount;
  final int historyCount;
  final int goalRulesCount;
  final int? schemaVersion;
  final DateTime? exportedAt;
  final String? appName;
  final String? parseError;
  final List<BackupIssue> fileIssues;
  final List<BackupPreviewItem> items;
  final List<Map<String, dynamic>> rawGlobalFoodMaps;
  final List<Map<String, dynamic>> rawHistoryMaps;
  final List<Map<String, dynamic>> rawGoalRuleMaps;
  final Map<String, dynamic>? rawUserSettings;

  bool get hasUserSettings => rawUserSettings != null;
  bool get isValid => parseError == null;

  BackupPreviewResult({
    required this.globalFoodsCount,
    required this.historyCount,
    this.goalRulesCount = 0,
    this.schemaVersion,
    this.exportedAt,
    this.appName,
    this.parseError,
    this.fileIssues = const [],
    this.items = const [],
    required this.rawGlobalFoodMaps,
    required this.rawHistoryMaps,
    this.rawGoalRuleMaps = const [],
    this.rawUserSettings,
  });
}

class BackupUtils {
  static const int currentSchemaVersion = 1;
  static const int _maxNameLength = 255;

  static const Set<String> _recognizedJsonKeys = {
    'globalFoods',
    'consumedFoodHistory',
    'data',
    'calorieGoalHistory',
    'userSettings',
  };

  /// Converts string, epoch int/double, or DateTime into DateTime
  static DateTime? parseToDateTime(dynamic input) {
    if (input == null) return null;
    if (input is DateTime) return input;
    if (input is int) {
      return DateTime.fromMillisecondsSinceEpoch(input, isUtc: true);
    }
    if (input is double) {
      if (input.isNaN || input.isInfinite) return null;
      return DateTime.fromMillisecondsSinceEpoch(input.toInt(), isUtc: true);
    }
    if (input is String) {
      final str = input.trim();
      if (str.isEmpty || str == 'null') return null;
      final parsed = DateTime.tryParse(str);
      if (parsed != null) return parsed;
      final epochInt = int.tryParse(str);
      if (epochInt != null) {
        return DateTime.fromMillisecondsSinceEpoch(epochInt, isUtc: true);
      }
    }
    return null;
  }

  /// Converts various date/timestamp formats into ISO 8601 String
  static String? parseToIso8601String(dynamic input) {
    final dt = parseToDateTime(input);
    return dt?.toUtc().toIso8601String();
  }

  static String _stripUtf8Bom(String input) {
    if (input.startsWith('\uFEFF')) {
      return input.substring(1);
    }
    return input;
  }

  /// Inspects raw backup file content and returns structured preview info,
  /// including per-item validation issues and file-level warnings.
  static BackupPreviewResult inspectBackupFile(
    String fileString,
    String fileExtension,
  ) {
    final cleanedInput = _stripUtf8Bom(fileString);
    List<Map<String, dynamic>> rawGlobalFoodMaps = [];
    List<Map<String, dynamic>> rawHistoryMaps = [];
    List<Map<String, dynamic>> rawGoalRuleMaps = [];
    Map<String, dynamic>? rawUserSettings;
    final fileIssues = <BackupIssue>[];
    final previewItems = <BackupPreviewItem>[];
    int? schemaVersion;
    DateTime? exportedAt;
    String? appName;
    String? parseError;

    final ext = fileExtension.toLowerCase().replaceAll('.', '');

    if (ext == 'json') {
      try {
        final decoded = jsonDecode(cleanedInput);
        if (decoded is Map<String, dynamic>) {
          appName = decoded['appName']?.toString();
          exportedAt = parseToDateTime(decoded['exportedAt']);
          final rawVersion = decoded['version'];
          if (rawVersion != null) {
            schemaVersion = _parseIntStrict(rawVersion);
            if (schemaVersion == null) {
              fileIssues.add(
                BackupIssue(
                  severity: BackupIssueSeverity.warning,
                  field: 'version',
                  message:
                      'Unrecognized backup schema version "$rawVersion". Verify items carefully before importing.',
                ),
              );
            } else if (schemaVersion > currentSchemaVersion) {
              fileIssues.add(
                BackupIssue(
                  severity: BackupIssueSeverity.warning,
                  field: 'version',
                  message:
                      'This backup uses a newer schema version ($schemaVersion > $currentSchemaVersion). Some fields may not import as expected.',
                ),
              );
            }
          }

          if (appName != null &&
              appName.trim().isNotEmpty &&
              appName.trim().toLowerCase() != 'calio') {
            fileIssues.add(
              BackupIssue(
                severity: BackupIssueSeverity.warning,
                field: 'appName',
                message:
                    'Backup appName is "$appName" instead of "Calio". Verify items carefully.',
              ),
            );
          }

          final hasRecognizedKey =
              decoded.keys.any(_recognizedJsonKeys.contains);
          if (!hasRecognizedKey) {
            parseError =
                'Unrecognized JSON backup format. Expected Calio sections (globalFoods, consumedFoodHistory, calorieGoalHistory, or userSettings).';
          } else {
            if (decoded['globalFoods'] is List) {
              final list = decoded['globalFoods'] as List;
              for (int i = 0; i < list.length; i++) {
                final entry = list[i];
                if (entry is Map) {
                  final map = Map<String, dynamic>.from(entry);
                  rawGlobalFoodMaps.add(map);
                  previewItems.add(
                    _buildFoodPreviewItem(
                      id: 'food_$i',
                      sourceIndex: i + 1,
                      rawMap: map,
                    ),
                  );
                } else {
                  previewItems.add(
                    _buildUnparseablePreviewItem(
                      id: 'food_$i',
                      kind: BackupItemKind.food,
                      sourceIndex: i + 1,
                      rawValue: entry,
                    ),
                  );
                }
              }
            } else if (decoded.containsKey('globalFoods') &&
                decoded['globalFoods'] != null) {
              fileIssues.add(
                const BackupIssue(
                  severity: BackupIssueSeverity.error,
                  field: 'globalFoods',
                  message: '"globalFoods" section is not a JSON list.',
                ),
              );
            }

            final dynamic historySection =
                decoded.containsKey('consumedFoodHistory')
                    ? decoded['consumedFoodHistory']
                    : decoded['data'];
            final historyKeyName = decoded.containsKey('consumedFoodHistory')
                ? 'consumedFoodHistory'
                : 'data';

            if (historySection is List) {
              for (int i = 0; i < historySection.length; i++) {
                final entry = historySection[i];
                if (entry is Map) {
                  final map = Map<String, dynamic>.from(entry);
                  rawHistoryMaps.add(map);
                  previewItems.add(
                    _buildHistoryPreviewItem(
                      id: 'hist_$i',
                      sourceIndex: i + 1,
                      rawMap: map,
                    ),
                  );
                } else {
                  previewItems.add(
                    _buildUnparseablePreviewItem(
                      id: 'hist_$i',
                      kind: BackupItemKind.history,
                      sourceIndex: i + 1,
                      rawValue: entry,
                    ),
                  );
                }
              }
            } else if (historySection != null) {
              fileIssues.add(
                BackupIssue(
                  severity: BackupIssueSeverity.error,
                  field: historyKeyName,
                  message: '"$historyKeyName" section is not a JSON list.',
                ),
              );
            }

            if (decoded['calorieGoalHistory'] is List) {
              final list = decoded['calorieGoalHistory'] as List;
              for (int i = 0; i < list.length; i++) {
                final entry = list[i];
                if (entry is Map) {
                  final map = Map<String, dynamic>.from(entry);
                  rawGoalRuleMaps.add(map);
                  previewItems.add(
                    _buildGoalRulePreviewItem(
                      id: 'goal_$i',
                      sourceIndex: i + 1,
                      rawMap: map,
                    ),
                  );
                } else {
                  previewItems.add(
                    _buildUnparseablePreviewItem(
                      id: 'goal_$i',
                      kind: BackupItemKind.goalRule,
                      sourceIndex: i + 1,
                      rawValue: entry,
                    ),
                  );
                }
              }
            } else if (decoded.containsKey('calorieGoalHistory') &&
                decoded['calorieGoalHistory'] != null) {
              fileIssues.add(
                const BackupIssue(
                  severity: BackupIssueSeverity.error,
                  field: 'calorieGoalHistory',
                  message: '"calorieGoalHistory" section is not a JSON list.',
                ),
              );
            }

            if (decoded['userSettings'] is Map) {
              rawUserSettings =
                  Map<String, dynamic>.from(decoded['userSettings'] as Map);
              previewItems.add(
                _buildUserSettingsPreviewItem(rawUserSettings),
              );
            } else if (decoded.containsKey('userSettings') &&
                decoded['userSettings'] != null) {
              fileIssues.add(
                const BackupIssue(
                  severity: BackupIssueSeverity.error,
                  field: 'userSettings',
                  message: '"userSettings" section is not a JSON object.',
                ),
              );
            }
          }
        } else if (decoded is List) {
          for (int i = 0; i < decoded.length; i++) {
            final entry = decoded[i];
            if (entry is Map) {
              final map = Map<String, dynamic>.from(entry);
              rawHistoryMaps.add(map);
              previewItems.add(
                _buildHistoryPreviewItem(
                  id: 'hist_$i',
                  sourceIndex: i + 1,
                  rawMap: map,
                ),
              );
            } else {
              previewItems.add(
                _buildUnparseablePreviewItem(
                  id: 'hist_$i',
                  kind: BackupItemKind.history,
                  sourceIndex: i + 1,
                  rawValue: entry,
                ),
              );
            }
          }
        } else {
          parseError = 'Invalid JSON root structure.';
        }
      } catch (e) {
        parseError = 'Invalid JSON backup file: $e';
      }
    } else if (ext == 'csv') {
      final parsedCsv = parseCsvToRowsChecked(cleanedInput);
      if (parsedCsv.hasUnclosedQuote) {
        parseError =
            'Malformed CSV file: detected an unclosed quotation mark.';
      } else {
        final csvMaps = _rowsToMaps(parsedCsv.rows);
        if (csvMaps.isNotEmpty) {
          final firstKeys = csvMaps.first.keys.toSet();
          if (firstKeys.contains('effectiveDate') &&
              firstKeys.contains('minimumGoalCalories')) {
            rawGoalRuleMaps = csvMaps;
            for (int i = 0; i < csvMaps.length; i++) {
              previewItems.add(
                _buildGoalRulePreviewItem(
                  id: 'goal_$i',
                  sourceIndex: i + 2,
                  rawMap: csvMaps[i],
                ),
              );
            }
          } else if (firstKeys.contains('quantity') ||
              firstKeys.contains('consumedAt') ||
              firstKeys.contains('globalFoodId') ||
              firstKeys.contains('depositoryFoodId')) {
            rawHistoryMaps = csvMaps;
            for (int i = 0; i < csvMaps.length; i++) {
              previewItems.add(
                _buildHistoryPreviewItem(
                  id: 'hist_$i',
                  sourceIndex: i + 2,
                  rawMap: csvMaps[i],
                ),
              );
            }
          } else {
            rawGlobalFoodMaps = csvMaps;
            for (int i = 0; i < csvMaps.length; i++) {
              previewItems.add(
                _buildFoodPreviewItem(
                  id: 'food_$i',
                  sourceIndex: i + 2,
                  rawMap: csvMaps[i],
                ),
              );
            }
          }
        }
      }
    } else {
      parseError =
          'Unsupported file format ".$ext". Please select a .json or .csv file.';
    }

    return BackupPreviewResult(
      globalFoodsCount: rawGlobalFoodMaps.length,
      historyCount: rawHistoryMaps.length,
      goalRulesCount: rawGoalRuleMaps.length,
      schemaVersion: schemaVersion,
      exportedAt: exportedAt,
      appName: appName,
      parseError: parseError,
      fileIssues: fileIssues,
      items: previewItems,
      rawGlobalFoodMaps: rawGlobalFoodMaps,
      rawHistoryMaps: rawHistoryMaps,
      rawGoalRuleMaps: rawGoalRuleMaps,
      rawUserSettings: rawUserSettings,
    );
  }

  static BackupPreviewItem _buildUnparseablePreviewItem({
    required String id,
    required BackupItemKind kind,
    required int sourceIndex,
    required dynamic rawValue,
  }) {
    final label = switch (kind) {
      BackupItemKind.food => 'Invalid food entry #$sourceIndex',
      BackupItemKind.history => 'Invalid history entry #$sourceIndex',
      BackupItemKind.goalRule => 'Invalid goal rule #$sourceIndex',
      BackupItemKind.userSettings => 'Invalid user settings',
    };
    return BackupPreviewItem(
      id: id,
      kind: kind,
      sourceIndex: sourceIndex,
      rawMap: const {},
      isParseable: false,
      title: label,
      subtitle: 'Raw value: $rawValue',
      staticIssues: const [
        BackupIssue(
          severity: BackupIssueSeverity.error,
          message: 'Entry is not a valid object. Remove it or fix the backup file.',
        ),
      ],
    );
  }

  static BackupPreviewItem _buildFoodPreviewItem({
    required String id,
    required int sourceIndex,
    required Map<String, dynamic> rawMap,
  }) {
    final issues = <BackupIssue>[];
    final uuid = _nonEmptyString(rawMap['uuid']);
    final rawName = _nonEmptyString(rawMap['name']);
    final displayName = rawName ?? 'Untitled Food (#$sourceIndex)';

    if (uuid == null) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.warning,
          field: 'uuid',
          message: 'Missing ID — a new UUID will be generated on import.',
        ),
      );
    }

    if (rawName == null) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'name',
          message: 'Missing or empty food name.',
        ),
      );
    } else if (rawName.length > _maxNameLength) {
      issues.add(
        BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'name',
          message:
              'Food name exceeds $_maxNameLength characters (${rawName.length}).',
        ),
      );
    }

    final calories = _validateNonNegativeDouble(
      rawMap['calories'],
      field: 'calories',
      label: 'Calories',
      issues: issues,
      defaultIfNull: 0.0,
    );
    final measurementValue = _validateNonNegativeDouble(
      rawMap['measurementValue'] ?? rawMap['weight'],
      field: 'measurementValue',
      label: 'Measurement value',
      issues: issues,
      defaultIfNull: 0.0,
    );
    _validateNonNegativeDouble(
      rawMap['price'],
      field: 'price',
      label: 'Price',
      issues: issues,
      defaultIfNull: 0.0,
    );
    _validateNonNegativeInt(
      rawMap['version'],
      field: 'version',
      label: 'Version',
      issues: issues,
    );

    final isHardDeleted = _parseBool(rawMap['isHardDeleted'], false);
    if (isHardDeleted) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'isHardDeleted',
          message:
              'Marked as permanently deleted (tombstone). Remove it to avoid deleting cloud data.',
        ),
      );
    }

    final deletedAt = parseToDateTime(rawMap['deletedAt']);
    if (!isHardDeleted && deletedAt != null) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.warning,
          field: 'deletedAt',
          message: 'Item is in Trash — will be imported as soft-deleted.',
        ),
      );
    }

    final measurementType = _nonEmptyString(rawMap['measurementType']) ?? 'g';
    final subtitle =
        '${_fmtNum(calories)} kcal • ${_fmtNum(measurementValue)} $measurementType';

    return BackupPreviewItem(
      id: id,
      kind: BackupItemKind.food,
      sourceIndex: sourceIndex,
      rawMap: rawMap,
      title: displayName,
      subtitle: subtitle,
      uuid: uuid,
      normalizedName: rawName?.trim().toLowerCase(),
      calories: calories,
      measurementValue: measurementValue,
      isSoftDeleted: deletedAt != null && !isHardDeleted,
      staticIssues: issues,
    );
  }

  static BackupPreviewItem _buildHistoryPreviewItem({
    required String id,
    required int sourceIndex,
    required Map<String, dynamic> rawMap,
  }) {
    final issues = <BackupIssue>[];
    final uuid = _nonEmptyString(rawMap['uuid']);
    final rawName = _nonEmptyString(rawMap['name']);
    final displayName = rawName ?? 'Unnamed Entry (#$sourceIndex)';

    if (uuid == null) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.warning,
          field: 'uuid',
          message: 'Missing ID — a new UUID will be generated on import.',
        ),
      );
    }

    if (rawName == null) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'name',
          message: 'Missing or empty meal name.',
        ),
      );
    } else if (rawName.length > _maxNameLength) {
      issues.add(
        BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'name',
          message:
              'Meal name exceeds $_maxNameLength characters (${rawName.length}).',
        ),
      );
    }

    final calories = _validateNonNegativeDouble(
      rawMap['calories'],
      field: 'calories',
      label: 'Calories',
      issues: issues,
      defaultIfNull: 0.0,
    );
    final measurementValue = _validateNonNegativeDouble(
      rawMap['measurementValue'] ?? rawMap['weight'],
      field: 'measurementValue',
      label: 'Measurement value',
      issues: issues,
      defaultIfNull: 0.0,
    );
    _validateNonNegativeDouble(
      rawMap['price'],
      field: 'price',
      label: 'Price',
      issues: issues,
      defaultIfNull: 0.0,
    );
    final quantity = _validateNonNegativeDouble(
      rawMap['quantity'],
      field: 'quantity',
      label: 'Quantity',
      issues: issues,
      defaultIfNull: 1.0,
    );
    _validateNonNegativeInt(
      rawMap['version'],
      field: 'version',
      label: 'Version',
      issues: issues,
    );

    final consumedAt =
        parseToDateTime(rawMap['consumedAt']) ?? parseToDateTime(rawMap['createdAt']);
    if (consumedAt == null) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'consumedAt',
          message: 'Missing or invalid consumedAt timestamp.',
        ),
      );
    }

    final isHardDeleted = _parseBool(rawMap['isHardDeleted'], false);
    if (isHardDeleted) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'isHardDeleted',
          message:
              'Marked as permanently deleted (tombstone). Remove it to avoid deleting cloud data.',
        ),
      );
    }

    final deletedAt = parseToDateTime(rawMap['deletedAt']);
    if (!isHardDeleted && deletedAt != null) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.warning,
          field: 'deletedAt',
          message: 'Entry is soft-deleted — will be imported as deleted.',
        ),
      );
    }

    final dateLabel = consumedAt != null
        ? DateFormat('yyyy-MM-dd HH:mm').format(consumedAt.toLocal())
        : 'Invalid date';
    final subtitle =
        '${_fmtNum(quantity)}× ${_fmtNum(calories)} kcal • $dateLabel';

    return BackupPreviewItem(
      id: id,
      kind: BackupItemKind.history,
      sourceIndex: sourceIndex,
      rawMap: rawMap,
      title: displayName,
      subtitle: subtitle,
      uuid: uuid,
      normalizedName: rawName?.trim().toLowerCase(),
      consumedAt: consumedAt,
      calories: calories,
      measurementValue: measurementValue,
      quantity: quantity,
      isSoftDeleted: deletedAt != null && !isHardDeleted,
      staticIssues: issues,
    );
  }

  static BackupPreviewItem _buildGoalRulePreviewItem({
    required String id,
    required int sourceIndex,
    required Map<String, dynamic> rawMap,
  }) {
    final issues = <BackupIssue>[];
    final effectiveDate = _nonEmptyString(rawMap['effectiveDate']);
    final hasValidDate = effectiveDate != null && _isValidIsoDate(effectiveDate);

    if (!hasValidDate) {
      issues.add(
        BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'effectiveDate',
          message:
              'Invalid effectiveDate "${effectiveDate ?? ''}" (expected YYYY-MM-DD).',
        ),
      );
    }

    final minGoal = _parseDoubleStrict(rawMap['minimumGoalCalories']);
    final maxGoal = _parseDoubleStrict(rawMap['maximumGoalCalories']);
    final exceeded = _parseDoubleStrict(rawMap['exceededCalories']);
    final maxCal = _parseDoubleStrict(rawMap['maxCalories']);

    if (minGoal == null || maxGoal == null || exceeded == null || maxCal == null) {
      issues.add(
        const BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'thresholds',
          message: 'Missing or non-numeric calorie goal thresholds.',
        ),
      );
    } else if (minGoal <= 0 ||
        minGoal >= maxGoal ||
        maxGoal >= exceeded ||
        exceeded >= maxCal) {
      issues.add(
        BackupIssue(
          severity: BackupIssueSeverity.error,
          field: 'thresholds',
          message:
              'Thresholds must satisfy 0 < min < max < exceeded < maxCal (got ${_fmtNum(minGoal)} / ${_fmtNum(maxGoal)} / ${_fmtNum(exceeded)} / ${_fmtNum(maxCal)}).',
        ),
      );
    }

    final title =
        effectiveDate != null ? 'Goal rule ($effectiveDate)' : 'Goal rule (#$sourceIndex)';
    final subtitle = (minGoal != null && maxGoal != null && exceeded != null && maxCal != null)
        ? '${_fmtNum(minGoal)} / ${_fmtNum(maxGoal)} / ${_fmtNum(exceeded)} / ${_fmtNum(maxCal)} kcal'
        : 'Incomplete goal thresholds';

    return BackupPreviewItem(
      id: id,
      kind: BackupItemKind.goalRule,
      sourceIndex: sourceIndex,
      rawMap: rawMap,
      title: title,
      subtitle: subtitle,
      effectiveDate: hasValidDate ? effectiveDate : null,
      staticIssues: issues,
    );
  }

  static BackupPreviewItem _buildUserSettingsPreviewItem(
    Map<String, dynamic> rawMap,
  ) {
    final issues = <BackupIssue>[];

    void checkRange(String key, double min, double max, {bool strictMin = false}) {
      if (!rawMap.containsKey(key) || rawMap[key] == null) return;
      final val = _parseDoubleStrict(rawMap[key]);
      if (val == null) {
        issues.add(
          BackupIssue(
            severity: BackupIssueSeverity.error,
            field: key,
            message: 'Invalid numeric value "${rawMap[key]}" for $key.',
          ),
        );
      } else if ((strictMin ? val <= min : val < min) || val > max) {
        issues.add(
          BackupIssue(
            severity: BackupIssueSeverity.error,
            field: key,
            message: '$key ($val) is outside allowed range.',
          ),
        );
      }
    }

    checkRange('weightKg', 0, 1000, strictMin: true);
    checkRange('heightCm', 0, 350, strictMin: true);
    checkRange('ageYears', 0, 150, strictMin: true);
    checkRange('deficitKcal', -5000, 5000);

    if (rawMap.containsKey('activityIndex') && rawMap['activityIndex'] != null) {
      final activity = _parseIntStrict(rawMap['activityIndex']);
      if (activity == null || activity < 0 || activity > 20) {
        issues.add(
          BackupIssue(
            severity: BackupIssueSeverity.error,
            field: 'activityIndex',
            message: 'Invalid activityIndex "${rawMap['activityIndex']}".',
          ),
        );
      }
    }

    final parts = <String>[];
    if (rawMap['isMale'] is bool) {
      parts.add((rawMap['isMale'] as bool) ? 'Male' : 'Female');
    }
    final w = _parseDoubleStrict(rawMap['weightKg']);
    if (w != null) parts.add('${_fmtNum(w)} kg');
    final h = _parseDoubleStrict(rawMap['heightCm']);
    if (h != null) parts.add('${_fmtNum(h)} cm');
    final a = _parseDoubleStrict(rawMap['ageYears']);
    if (a != null) parts.add('${_fmtNum(a)} yrs');

    return BackupPreviewItem(
      id: 'settings_0',
      kind: BackupItemKind.userSettings,
      sourceIndex: 1,
      rawMap: rawMap,
      title: 'User Settings Profile',
      subtitle: parts.isNotEmpty ? parts.join(' • ') : 'Profile & calorie bar settings',
      staticIssues: issues,
    );
  }

  static double _validateNonNegativeDouble(
    dynamic rawValue, {
    required String field,
    required String label,
    required List<BackupIssue> issues,
    required double defaultIfNull,
  }) {
    if (rawValue == null || (rawValue is String && rawValue.trim().isEmpty)) {
      return defaultIfNull;
    }
    final parsed = _parseDoubleStrict(rawValue);
    if (parsed == null) {
      issues.add(
        BackupIssue(
          severity: BackupIssueSeverity.error,
          field: field,
          message: '$label has invalid number "$rawValue".',
        ),
      );
      return defaultIfNull;
    }
    if (parsed < 0) {
      issues.add(
        BackupIssue(
          severity: BackupIssueSeverity.error,
          field: field,
          message: '$label cannot be negative ($parsed).',
        ),
      );
      return 0.0;
    }
    return parsed;
  }

  static void _validateNonNegativeInt(
    dynamic rawValue, {
    required String field,
    required String label,
    required List<BackupIssue> issues,
  }) {
    if (rawValue == null || (rawValue is String && rawValue.trim().isEmpty)) {
      return;
    }
    final parsed = _parseIntStrict(rawValue);
    if (parsed == null) {
      issues.add(
        BackupIssue(
          severity: BackupIssueSeverity.error,
          field: field,
          message: '$label has invalid integer "$rawValue".',
        ),
      );
    } else if (parsed < 0) {
      issues.add(
        BackupIssue(
          severity: BackupIssueSeverity.error,
          field: field,
          message: '$label cannot be negative ($parsed).',
        ),
      );
    }
  }

  static String _fmtNum(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }

  /// Encodes list of maps into RFC-4180 compliant CSV string
  static String encodeCsv(List<String> headers, List<Map<String, dynamic>> rows) {
    final StringBuffer buffer = StringBuffer();

    // Header line
    buffer.writeln(headers.map(_escapeCsvCell).join(','));

    // Data rows
    for (var row in rows) {
      final line = headers.map((header) {
        final val = row[header];
        if (val == null) return '';
        return _escapeCsvCell(val.toString());
      }).join(',');
      buffer.writeln(line);
    }

    return buffer.toString();
  }

  static String _escapeCsvCell(String input) {
    final String escaped = input.replaceAll('"', '""');
    if (escaped.contains(',') ||
        escaped.contains('\n') ||
        escaped.contains('\r') ||
        escaped.contains('"')) {
      return '"$escaped"';
    }
    return escaped;
  }

  /// RFC-4180 compliant CSV parser that also reports unclosed quotes.
  static ({List<List<String>> rows, bool hasUnclosedQuote}) parseCsvToRowsChecked(
    String input,
  ) {
    final cleaned = _stripUtf8Bom(input);
    final rows = <List<String>>[];
    final currentCell = StringBuffer();
    final currentRow = <String>[];
    bool inQuotes = false;

    for (int i = 0; i < cleaned.length; i++) {
      final char = cleaned[i];

      if (inQuotes) {
        if (char == '"') {
          if (i + 1 < cleaned.length && cleaned[i + 1] == '"') {
            currentCell.write('"');
            i++; // Skip escaped quote
          } else {
            inQuotes = false;
          }
        } else {
          currentCell.write(char);
        }
      } else {
        if (char == '"') {
          inQuotes = true;
        } else if (char == ',') {
          currentRow.add(currentCell.toString());
          currentCell.clear();
        } else if (char == '\n' || char == '\r') {
          if (char == '\r' && i + 1 < cleaned.length && cleaned[i + 1] == '\n') {
            i++;
          }
          currentRow.add(currentCell.toString());
          currentCell.clear();
          if (currentRow.any((cell) => cell.isNotEmpty) || currentRow.length > 1) {
            rows.add(List.from(currentRow));
          }
          currentRow.clear();
        } else {
          currentCell.write(char);
        }
      }
    }

    if (currentCell.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(currentCell.toString());
      if (currentRow.any((cell) => cell.isNotEmpty) || currentRow.length > 1) {
        rows.add(currentRow);
      }
    }

    return (rows: rows, hasUnclosedQuote: inQuotes);
  }

  /// RFC-4180 compliant CSV Parser handling quotes, escaped quotes, and multiline cells
  static List<List<String>> parseCsvToRows(String input) {
    return parseCsvToRowsChecked(input).rows;
  }

  static const Set<String> _csvStringHeaders = {
    'uuid',
    'depositoryFoodId',
    'globalFoodId',
    'name',
    'description',
    'measurementType',
    'currency',
    'effectiveDate',
  };

  /// Parses CSV rows into Maps based on header row
  static List<Map<String, dynamic>> parseCsvToMaps(String csvString) {
    return _rowsToMaps(parseCsvToRows(csvString));
  }

  static List<Map<String, dynamic>> _rowsToMaps(List<List<String>> rows) {
    if (rows.length < 2) return [];

    final headers = rows.first.map((h) => h.trim()).toList();
    final List<Map<String, dynamic>> results = [];

    for (int i = 1; i < rows.length; i++) {
      final row = rows[i];
      final Map<String, dynamic> rowMap = {};
      for (int j = 0; j < headers.length; j++) {
        final header = headers[j];
        if (header.isEmpty) continue;
        if (j < row.length) {
          final val = row[j];
          final trimmedVal = val.trim();

          if (_csvStringHeaders.contains(header)) {
            rowMap[header] = trimmedVal.isEmpty ? null : val;
          } else if (trimmedVal == 'null' || trimmedVal.isEmpty) {
            rowMap[header] = null;
          } else if (trimmedVal == 'true') {
            rowMap[header] = true;
          } else if (trimmedVal == 'false') {
            rowMap[header] = false;
          } else if (double.tryParse(trimmedVal) != null && trimmedVal.contains('.')) {
            rowMap[header] = double.parse(trimmedVal);
          } else if (int.tryParse(trimmedVal) != null) {
            rowMap[header] = int.parse(trimmedVal);
          } else {
            rowMap[header] = val;
          }
        }
      }
      if (rowMap.isNotEmpty && rowMap.values.any((v) => v != null)) {
        results.add(rowMap);
      }
    }

    return results;
  }

  /// Bumps `updatedAt` to `now` on restored rows so older backups don't silently
  /// lose Cloud Sync Last-Write-Wins, while preserving `consumedAt` and `createdAt`.
  static void applyRestoreTimestamps({
    required List<Map<String, dynamic>> foodMaps,
    required List<Map<String, dynamic>> historyMaps,
    List<Map<String, dynamic>> goalRuleMaps = const [],
  }) {
    final now = DateTime.now().toUtc();
    int offset = 0;
    for (final fMap in foodMaps) {
      fMap['updatedAt'] = now.add(Duration(milliseconds: offset++)).toIso8601String();
    }
    for (final hMap in historyMaps) {
      hMap['updatedAt'] = now.add(Duration(milliseconds: offset++)).toIso8601String();
    }
    for (final gMap in goalRuleMaps) {
      gMap['updatedAt'] = now.add(Duration(milliseconds: offset++)).toIso8601String();
    }
  }

  /// Adjusts timestamps in global food, history, and goal rule maps to `now`
  /// (including moving `consumedAt` to today while preserving relative order).
  static void applyFreshTimestamps({
    required List<Map<String, dynamic>> foodMaps,
    required List<Map<String, dynamic>> historyMaps,
    List<Map<String, dynamic>> goalRuleMaps = const [],
  }) {
    final baseNow = DateTime.now().toUtc();

    if (foodMaps.isNotEmpty) {
      foodMaps.sort((a, b) => _compareTimestamps(a['createdAt'], b['createdAt']));
      for (int i = 0; i < foodMaps.length; i++) {
        final newTime = baseNow.add(Duration(milliseconds: i)).toIso8601String();
        foodMaps[i]['createdAt'] = newTime;
        foodMaps[i]['updatedAt'] = newTime;
      }
    }

    if (historyMaps.isNotEmpty) {
      historyMaps.sort((a, b) => _compareTimestamps(a['consumedAt'] ?? a['createdAt'], b['consumedAt'] ?? b['createdAt']));
      final historyBaseNow = baseNow.add(Duration(milliseconds: foodMaps.length));
      for (int i = 0; i < historyMaps.length; i++) {
        final newTime = historyBaseNow.add(Duration(milliseconds: i)).toIso8601String();
        historyMaps[i]['consumedAt'] = newTime;
        historyMaps[i]['createdAt'] = newTime;
        historyMaps[i]['updatedAt'] = newTime;
      }
    }

    if (goalRuleMaps.isNotEmpty) {
      final goalBaseNow =
          baseNow.add(Duration(milliseconds: foodMaps.length + historyMaps.length));
      for (int i = 0; i < goalRuleMaps.length; i++) {
        goalRuleMaps[i]['updatedAt'] =
            goalBaseNow.add(Duration(milliseconds: i)).toIso8601String();
      }
    }
  }

  /// Generates new unique UUIDs for depository foods and consumed entries, remapping depositoryFoodId references
  static void prepareForDuplicateImport({
    required List<Map<String, dynamic>> foodMaps,
    required List<Map<String, dynamic>> historyMaps,
  }) {
    final Map<String, String> uuidRemap = {};

    for (var fMap in foodMaps) {
      final oldUuid = _nonEmptyString(fMap['uuid']);
      final newUuid = const Uuid().v4();
      if (oldUuid != null) {
        uuidRemap[oldUuid] = newUuid;
      }
      fMap['uuid'] = newUuid;
    }

    for (var hMap in historyMaps) {
      hMap['uuid'] = const Uuid().v4();
      final oldGlobalId = _nonEmptyString(hMap['depositoryFoodId']) ??
          _nonEmptyString(hMap['globalFoodId']);
      if (oldGlobalId != null && uuidRemap.containsKey(oldGlobalId)) {
        hMap['depositoryFoodId'] = uuidRemap[oldGlobalId];
      } else if (oldGlobalId != null) {
        hMap['depositoryFoodId'] = oldGlobalId;
      }
    }
  }

  static int _compareTimestamps(dynamic a, dynamic b) {
    final dtA = parseToDateTime(a);
    final dtB = parseToDateTime(b);
    if (dtA == null && dtB == null) return 0;
    if (dtA == null) return -1;
    if (dtB == null) return 1;
    return dtA.compareTo(dtB);
  }

  static String? _nonEmptyString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    if (str.isEmpty || str == 'null') return null;
    return str;
  }

  static String _sanitizeName(dynamic value, String fallback) {
    final str = _nonEmptyString(value);
    if (str == null) return fallback;
    if (str.length > _maxNameLength) {
      return str.substring(0, _maxNameLength);
    }
    return str;
  }

  static double? _parseDoubleStrict(dynamic value) {
    if (value == null) return null;
    double? parsed;
    if (value is num) {
      parsed = value.toDouble();
    } else if (value is String) {
      parsed = double.tryParse(value.trim());
    }
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return null;
    }
    return parsed;
  }

  static int? _parseIntStrict(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) {
      if (value.isNaN || value.isInfinite) return null;
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  static double _parseDouble(dynamic value, double fallback) {
    return _parseDoubleStrict(value) ?? fallback;
  }

  static double _parseNonNegativeDouble(dynamic value, double fallback) {
    final parsed = _parseDouble(value, fallback);
    return parsed < 0 ? 0.0 : parsed;
  }

  static int _parseInt(dynamic value, int fallback) {
    return _parseIntStrict(value) ?? fallback;
  }

  static int _parseNonNegativeInt(dynamic value, int fallback) {
    final parsed = _parseInt(value, fallback);
    return parsed < 0 ? 0 : parsed;
  }

  static bool _parseBool(dynamic value, bool fallback) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return fallback;
  }

  static bool _isValidIsoDate(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) return false;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return false;
    final dt = DateTime.utc(year, month, day);
    return dt.year == year && dt.month == month && dt.day == day;
  }

  static DepositoryFood sanitizeDepositoryFood(Map<String, dynamic> rawMap) {
    final map = Map<String, dynamic>.from(rawMap);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    map['uuid'] = _nonEmptyString(map['uuid']) ?? const Uuid().v4();
    map['name'] = _sanitizeName(map['name'], 'Untitled Food');
    map['description'] = _nonEmptyString(map['description']) ?? '';

    map['calories'] = _parseNonNegativeDouble(map['calories'], 0.0);
    map['measurementValue'] =
        _parseNonNegativeDouble(map['measurementValue'] ?? map['weight'], 0.0);
    map['measurementType'] = _nonEmptyString(map['measurementType']) ?? 'g';
    map['price'] = _parseNonNegativeDouble(map['price'], 0.0);
    map['currency'] = _nonEmptyString(map['currency']) ?? '₹';
    map['version'] = _parseNonNegativeInt(map['version'], 0);

    map['createdAt'] = parseToIso8601String(map['createdAt']) ?? nowIso;
    map['updatedAt'] = parseToIso8601String(map['updatedAt']) ?? map['createdAt'];
    map['deletedAt'] = parseToIso8601String(map['deletedAt']);
    // Never import hard-delete tombstones from backups (avoids cloud deletion).
    map['isHardDeleted'] = false;
    // Mark imported items as pending cloud sync so restores/duplicates push to cloud.
    map['cloudSyncStatus'] = 1;

    return DepositoryFood.fromJson(map);
  }

  static ConsumedFoodHistoryEntry sanitizeConsumedHistory(Map<String, dynamic> rawMap) {
    final map = Map<String, dynamic>.from(rawMap);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    map['uuid'] = _nonEmptyString(map['uuid']) ?? const Uuid().v4();
    map['depositoryFoodId'] = _nonEmptyString(map['depositoryFoodId']) ??
        _nonEmptyString(map['globalFoodId']);
    map['name'] = _sanitizeName(map['name'], 'Consumed Item');
    map['description'] = _nonEmptyString(map['description']) ?? '';

    map['calories'] = _parseNonNegativeDouble(map['calories'], 0.0);
    map['measurementValue'] =
        _parseNonNegativeDouble(map['measurementValue'] ?? map['weight'], 0.0);
    map['measurementType'] = _nonEmptyString(map['measurementType']) ?? 'g';
    map['price'] = _parseNonNegativeDouble(map['price'], 0.0);
    map['currency'] = _nonEmptyString(map['currency']) ?? '₹';
    map['quantity'] = _parseNonNegativeDouble(map['quantity'], 1.0);
    map['consumedAt'] =
        parseToIso8601String(map['consumedAt']) ??
        parseToIso8601String(map['createdAt']) ??
        nowIso;
    map['version'] = _parseNonNegativeInt(map['version'], 0);

    map['createdAt'] = parseToIso8601String(map['createdAt']) ?? nowIso;
    map['updatedAt'] = parseToIso8601String(map['updatedAt']) ?? map['createdAt'];
    map['deletedAt'] = parseToIso8601String(map['deletedAt']);
    map['isHardDeleted'] = false;
    map['cloudSyncStatus'] = 1;

    return ConsumedFoodHistoryEntry.fromJson(map);
  }

  static CalorieGoalHistoryEntry? trySanitizeGoalRule(
    Map<String, dynamic> rawMap,
  ) {
    final map = Map<String, dynamic>.from(rawMap);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final effectiveDate = _nonEmptyString(map['effectiveDate']) ?? '1970-01-01';
    if (!_isValidIsoDate(effectiveDate)) {
      AppLogger.w(
        "BackupUtils: Skipped goal rule with invalid effectiveDate '$effectiveDate'.",
      );
      return null;
    }

    final minGoal = _parseDouble(map['minimumGoalCalories'], double.nan);
    final maxGoal = _parseDouble(map['maximumGoalCalories'], double.nan);
    final exceeded = _parseDouble(map['exceededCalories'], double.nan);
    final maxCal = _parseDouble(map['maxCalories'], double.nan);

    if (minGoal.isNaN ||
        maxGoal.isNaN ||
        exceeded.isNaN ||
        maxCal.isNaN ||
        minGoal <= 0 ||
        minGoal >= maxGoal ||
        maxGoal >= exceeded ||
        exceeded >= maxCal) {
      AppLogger.w(
        "BackupUtils: Skipped invalid goal rule for '$effectiveDate' ($minGoal, $maxGoal, $exceeded, $maxCal).",
      );
      return null;
    }

    map['effectiveDate'] = effectiveDate;
    map['minimumGoalCalories'] = minGoal;
    map['maximumGoalCalories'] = maxGoal;
    map['exceededCalories'] = exceeded;
    map['maxCalories'] = maxCal;
    map['updatedAt'] = parseToIso8601String(map['updatedAt']) ?? nowIso;
    map['cloudSyncStatus'] = 1;

    return CalorieGoalHistoryEntry.fromJson(map);
  }
}
