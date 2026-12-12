import 'dart:convert';
import 'package:uuid/uuid.dart';

import '../../../core/utils/logger.dart';
import '../../../database/drift/local_database.dart';

class BackupPreviewResult {
  final int globalFoodsCount;
  final int historyCount;
  final int goalRulesCount;
  final DateTime? exportedAt;
  final String? appName;
  final String? parseError;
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
    this.exportedAt,
    this.appName,
    this.parseError,
    required this.rawGlobalFoodMaps,
    required this.rawHistoryMaps,
    this.rawGoalRuleMaps = const [],
    this.rawUserSettings,
  });
}

class BackupUtils {
  static const int _maxNameLength = 255;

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

  /// Inspects raw backup file content and returns structured preview info
  static BackupPreviewResult inspectBackupFile(
    String fileString,
    String fileExtension,
  ) {
    final cleanedInput = _stripUtf8Bom(fileString);
    List<Map<String, dynamic>> rawGlobalFoodMaps = [];
    List<Map<String, dynamic>> rawHistoryMaps = [];
    List<Map<String, dynamic>> rawGoalRuleMaps = [];
    Map<String, dynamic>? rawUserSettings;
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

          if (decoded['globalFoods'] is List) {
            rawGlobalFoodMaps = (decoded['globalFoods'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['consumedFoodHistory'] is List) {
            rawHistoryMaps = (decoded['consumedFoodHistory'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          } else if (decoded['data'] is List) {
            rawHistoryMaps = (decoded['data'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['calorieGoalHistory'] is List) {
            rawGoalRuleMaps = (decoded['calorieGoalHistory'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['userSettings'] is Map) {
            rawUserSettings =
                Map<String, dynamic>.from(decoded['userSettings'] as Map);
          }
        } else if (decoded is List) {
          rawHistoryMaps = decoded
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        } else {
          parseError = 'Invalid JSON root structure.';
        }
      } catch (e) {
        parseError = 'Invalid JSON backup file: $e';
      }
    } else if (ext == 'csv') {
      final csvMaps = parseCsvToMaps(cleanedInput);
      if (csvMaps.isNotEmpty) {
        final firstKeys = csvMaps.first.keys.toSet();
        if (firstKeys.contains('effectiveDate') &&
            firstKeys.contains('minimumGoalCalories')) {
          rawGoalRuleMaps = csvMaps;
        } else if (firstKeys.contains('quantity') ||
            firstKeys.contains('consumedAt') ||
            firstKeys.contains('globalFoodId') ||
            firstKeys.contains('depositoryFoodId')) {
          rawHistoryMaps = csvMaps;
        } else {
          rawGlobalFoodMaps = csvMaps;
        }
      }
    } else {
      parseError = 'Unsupported file format ".$ext". Please select a .json or .csv file.';
    }

    return BackupPreviewResult(
      globalFoodsCount: rawGlobalFoodMaps.length,
      historyCount: rawHistoryMaps.length,
      goalRulesCount: rawGoalRuleMaps.length,
      exportedAt: exportedAt,
      appName: appName,
      parseError: parseError,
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

    return rows;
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
    final rows = parseCsvToRows(csvString);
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

          if (trimmedVal == 'null' || trimmedVal.isEmpty) {
            rowMap[header] = null;
          } else if (_csvStringHeaders.contains(header)) {
            rowMap[header] = val;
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

  static double _parseDouble(dynamic value, double fallback) {
    if (value == null) return fallback;
    double? parsed;
    if (value is num) {
      parsed = value.toDouble();
    } else if (value is String) {
      parsed = double.tryParse(value.trim());
    }
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return fallback;
    }
    return parsed;
  }

  static int _parseInt(dynamic value, int fallback) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) {
      if (value.isNaN || value.isInfinite) return fallback;
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim()) ?? fallback;
    }
    return fallback;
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

    map['calories'] = _parseDouble(map['calories'], 0.0);
    map['measurementValue'] =
        _parseDouble(map['measurementValue'] ?? map['weight'], 0.0);
    map['measurementType'] = _nonEmptyString(map['measurementType']) ?? 'g';
    map['price'] = _parseDouble(map['price'], 0.0);
    map['currency'] = _nonEmptyString(map['currency']) ?? '₹';
    map['version'] = _parseInt(map['version'], 0);

    map['createdAt'] = parseToIso8601String(map['createdAt']) ?? nowIso;
    map['updatedAt'] = parseToIso8601String(map['updatedAt']) ?? map['createdAt'];
    map['deletedAt'] = parseToIso8601String(map['deletedAt']);
    map['isHardDeleted'] = _parseBool(map['isHardDeleted'], false);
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

    map['calories'] = _parseDouble(map['calories'], 0.0);
    map['measurementValue'] =
        _parseDouble(map['measurementValue'] ?? map['weight'], 0.0);
    map['measurementType'] = _nonEmptyString(map['measurementType']) ?? 'g';
    map['price'] = _parseDouble(map['price'], 0.0);
    map['currency'] = _nonEmptyString(map['currency']) ?? '₹';
    map['quantity'] = _parseDouble(map['quantity'], 1.0);
    map['consumedAt'] =
        parseToIso8601String(map['consumedAt']) ??
        parseToIso8601String(map['createdAt']) ??
        nowIso;
    map['version'] = _parseInt(map['version'], 0);

    map['createdAt'] = parseToIso8601String(map['createdAt']) ?? nowIso;
    map['updatedAt'] = parseToIso8601String(map['updatedAt']) ?? map['createdAt'];
    map['deletedAt'] = parseToIso8601String(map['deletedAt']);
    map['isHardDeleted'] = _parseBool(map['isHardDeleted'], false);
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

  static CalorieGoalHistoryEntry sanitizeGoalRule(Map<String, dynamic> rawMap) {
    final validated = trySanitizeGoalRule(rawMap);
    if (validated != null) return validated;

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final candidateDate = _nonEmptyString(rawMap['effectiveDate']);
    final effectiveDate =
        (candidateDate != null && _isValidIsoDate(candidateDate))
            ? candidateDate
            : '1970-01-01';

    return CalorieGoalHistoryEntry.fromJson({
      'effectiveDate': effectiveDate,
      'minimumGoalCalories': 1500.0,
      'maximumGoalCalories': 1700.0,
      'exceededCalories': 2500.0,
      'maxCalories': 3500.0,
      'updatedAt': parseToIso8601String(rawMap['updatedAt']) ?? nowIso,
      'cloudSyncStatus': 1,
    });
  }
}
