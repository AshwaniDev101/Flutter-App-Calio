import 'dart:convert';
import 'package:uuid/uuid.dart';

import '../../../database/drift/local_database.dart';

class BackupPreviewResult {
  final int globalFoodsCount;
  final int historyCount;
  final int goalRulesCount;
  final DateTime? exportedAt;
  final String? appName;
  final List<Map<String, dynamic>> rawGlobalFoodMaps;
  final List<Map<String, dynamic>> rawHistoryMaps;
  final List<Map<String, dynamic>> rawGoalRuleMaps;
  final Map<String, dynamic>? rawUserSettings;

  bool get hasUserSettings => rawUserSettings != null;

  BackupPreviewResult({
    required this.globalFoodsCount,
    required this.historyCount,
    this.goalRulesCount = 0,
    this.exportedAt,
    this.appName,
    required this.rawGlobalFoodMaps,
    required this.rawHistoryMaps,
    this.rawGoalRuleMaps = const [],
    this.rawUserSettings,
  });
}

class BackupUtils {
  /// Converts string, epoch int/double, or DateTime into DateTime
  static DateTime? parseToDateTime(dynamic input) {
    if (input == null) return null;
    if (input is DateTime) return input;
    if (input is int) {
      return DateTime.fromMillisecondsSinceEpoch(input, isUtc: true);
    }
    if (input is double) {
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

  /// Inspects raw backup file content and returns structured preview info
  static BackupPreviewResult inspectBackupFile(String fileString, String fileExtension) {
    List<Map<String, dynamic>> rawGlobalFoodMaps = [];
    List<Map<String, dynamic>> rawHistoryMaps = [];
    List<Map<String, dynamic>> rawGoalRuleMaps = [];
    Map<String, dynamic>? rawUserSettings;
    DateTime? exportedAt;
    String? appName;

    final ext = fileExtension.toLowerCase().replaceAll('.', '');

    if (ext == 'json') {
      try {
        final decoded = jsonDecode(fileString);
        if (decoded is Map<String, dynamic>) {
          appName = decoded['appName']?.toString();
          exportedAt = parseToDateTime(decoded['exportedAt']);

          if (decoded['globalFoods'] is List) {
            rawGlobalFoodMaps = (decoded['globalFoods'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['consumedFoodHistory'] is List) {
            rawHistoryMaps = (decoded['consumedFoodHistory'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          } else if (decoded['data'] is List) {
            rawHistoryMaps = (decoded['data'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['calorieGoalHistory'] is List) {
            rawGoalRuleMaps = (decoded['calorieGoalHistory'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['userSettings'] is Map<String, dynamic>) {
            rawUserSettings =
                Map<String, dynamic>.from(decoded['userSettings'] as Map);
          }
        } else if (decoded is List) {
          rawHistoryMaps = decoded
              .whereType<Map<String, dynamic>>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {}
    } else if (ext == 'csv') {
      final csvMaps = parseCsvToMaps(fileString);
      if (csvMaps.isNotEmpty) {
        final firstKeys = csvMaps.first.keys.toSet();
        if (firstKeys.contains('quantity') || firstKeys.contains('consumedAt') || firstKeys.contains('globalFoodId') || firstKeys.contains('depositoryFoodId')) {
          rawHistoryMaps = csvMaps;
        } else {
          rawGlobalFoodMaps = csvMaps;
        }
      }
    }

    return BackupPreviewResult(
      globalFoodsCount: rawGlobalFoodMaps.length,
      historyCount: rawHistoryMaps.length,
      goalRulesCount: rawGoalRuleMaps.length,
      exportedAt: exportedAt,
      appName: appName,
      rawGlobalFoodMaps: rawGlobalFoodMaps,
      rawHistoryMaps: rawHistoryMaps,
      rawGoalRuleMaps: rawGoalRuleMaps,
      rawUserSettings: rawUserSettings,
    );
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

  /// RFC-4180 compliant CSV Parser handling quotes, escaped quotes, and multiline cells
  static List<List<String>> parseCsvToRows(String input) {
    final rows = <List<String>>[];
    final currentCell = StringBuffer();
    final currentRow = <String>[];
    bool inQuotes = false;

    for (int i = 0; i < input.length; i++) {
      final char = input[i];

      if (inQuotes) {
        if (char == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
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
          if (char == '\r' && i + 1 < input.length && input[i + 1] == '\n') {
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

    return rows;
  }

  /// Parses CSV rows into Maps based on header row
  static List<Map<String, dynamic>> parseCsvToMaps(String csvString) {
    final rows = parseCsvToRows(csvString);
    if (rows.length < 2) return [];

    final headers = rows.first.map((h) => h.trim()).toList();
    final List<Map<String, dynamic>> results = [];

    for (int i = 1; i < rows.length; i++) {
      final row = rows[i];
      final Map<String, dynamic> rowMap = {};
      for (int j = 0; j < headers.length; j++) {
        if (j < row.length) {
          String val = row[j];
          String trimmedVal = val.trim();

          if (trimmedVal == 'null' || trimmedVal.isEmpty) {
            rowMap[headers[j]] = null;
          } else if (trimmedVal == 'true') {
            rowMap[headers[j]] = true;
          } else if (trimmedVal == 'false') {
            rowMap[headers[j]] = false;
          } else if (double.tryParse(trimmedVal) != null && trimmedVal.contains('.')) {
            rowMap[headers[j]] = double.parse(trimmedVal);
          } else if (int.tryParse(trimmedVal) != null) {
            rowMap[headers[j]] = int.parse(trimmedVal);
          } else {
            rowMap[headers[j]] = val;
          }
        }
      }
      if (rowMap.isNotEmpty) {
        results.add(rowMap);
      }
    }

    return results;
  }

  /// Adjusts timestamps in global food and history maps to `now`
  static void applyFreshTimestamps({
    required List<Map<String, dynamic>> foodMaps,
    required List<Map<String, dynamic>> historyMaps,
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
  }

  /// Generates new unique UUIDs for depository foods and consumed entries, remapping depositoryFoodId references
  static void prepareForDuplicateImport({
    required List<Map<String, dynamic>> foodMaps,
    required List<Map<String, dynamic>> historyMaps,
  }) {
    final Map<String, String> uuidRemap = {};

    for (var fMap in foodMaps) {
      final oldUuid = fMap['uuid']?.toString();
      final newUuid = const Uuid().v4();
      if (oldUuid != null && oldUuid.isNotEmpty) {
        uuidRemap[oldUuid] = newUuid;
      }
      fMap['uuid'] = newUuid;
    }

    for (var hMap in historyMaps) {
      hMap['uuid'] = const Uuid().v4();
      final oldGlobalId = hMap['depositoryFoodId']?.toString() ?? hMap['globalFoodId']?.toString();
      if (oldGlobalId != null && uuidRemap.containsKey(oldGlobalId)) {
        hMap['depositoryFoodId'] = uuidRemap[oldGlobalId];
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

  static DepositoryFood sanitizeDepositoryFood(Map<String, dynamic> rawMap) {
    final map = Map<String, dynamic>.from(rawMap);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    map['uuid'] ??= const Uuid().v4();
    map['name'] ??= 'Untitled Food';

    map['calories'] = (map['calories'] as num?)?.toDouble() ?? 0.0;
    map['weight'] = (map['weight'] as num?)?.toDouble() ?? 0.0;
    map['version'] = map['version'] is int ? map['version'] : int.tryParse(map['version']?.toString() ?? '') ?? 0;

    map['createdAt'] = parseToIso8601String(map['createdAt']) ?? nowIso;
    map['updatedAt'] = parseToIso8601String(map['updatedAt']) ?? map['createdAt'];
    map['deletedAt'] = parseToIso8601String(map['deletedAt']);
    map['isHardDeleted'] = map['isHardDeleted'] == true;
    map['cloudSyncStatus'] = map['cloudSyncStatus'] is int ? map['cloudSyncStatus'] : int.tryParse(map['cloudSyncStatus']?.toString() ?? '') ?? 1;

    return DepositoryFood.fromJson(map);
  }

  static ConsumedFoodHistoryEntry sanitizeConsumedHistory(Map<String, dynamic> rawMap) {
    final map = Map<String, dynamic>.from(rawMap);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    map['uuid'] ??= const Uuid().v4();
    map['depositoryFoodId'] = map['depositoryFoodId']?.toString() ?? map['globalFoodId']?.toString();
    map['name'] ??= 'Consumed Item';

    map['calories'] = (map['calories'] as num?)?.toDouble() ?? 0.0;
    map['weight'] = (map['weight'] as num?)?.toDouble() ?? 0.0;
    map['quantity'] = (map['quantity'] as num?)?.toDouble() ?? 1.0;
    map['consumedAt'] = parseToIso8601String(map['consumedAt']) ?? parseToIso8601String(map['createdAt']) ?? nowIso;
    map['version'] = map['version'] is int ? map['version'] : int.tryParse(map['version']?.toString() ?? '') ?? 0;

    map['createdAt'] = parseToIso8601String(map['createdAt']) ?? nowIso;
    map['updatedAt'] = parseToIso8601String(map['updatedAt']) ?? map['createdAt'];
    map['deletedAt'] = parseToIso8601String(map['deletedAt']);
    map['isHardDeleted'] = map['isHardDeleted'] == true;
    map['cloudSyncStatus'] = map['cloudSyncStatus'] is int ? map['cloudSyncStatus'] : int.tryParse(map['cloudSyncStatus']?.toString() ?? '') ?? 1;

    return ConsumedFoodHistoryEntry.fromJson(map);
  }

  static CalorieGoalHistoryEntry sanitizeGoalRule(Map<String, dynamic> rawMap) {
    final map = Map<String, dynamic>.from(rawMap);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    map['effectiveDate'] = (map['effectiveDate']?.toString().trim().isNotEmpty ?? false)
        ? map['effectiveDate'].toString().trim()
        : '1970-01-01';
    map['minimumGoalCalories'] = (map['minimumGoalCalories'] as num?)?.toDouble() ?? 1500.0;
    map['maximumGoalCalories'] = (map['maximumGoalCalories'] as num?)?.toDouble() ?? 1700.0;
    map['exceededCalories'] = (map['exceededCalories'] as num?)?.toDouble() ?? 2500.0;
    map['maxCalories'] = (map['maxCalories'] as num?)?.toDouble() ?? 3500.0;
    map['updatedAt'] = parseToIso8601String(map['updatedAt']) ?? nowIso;
    map['cloudSyncStatus'] = map['cloudSyncStatus'] is int
        ? map['cloudSyncStatus']
        : int.tryParse(map['cloudSyncStatus']?.toString() ?? '') ?? 1;

    return CalorieGoalHistoryEntry.fromJson(map);
  }
}
