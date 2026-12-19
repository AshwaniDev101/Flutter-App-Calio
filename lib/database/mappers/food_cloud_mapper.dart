import '../../core/helpers/timestamp_helper.dart';
import '../../core/utils/logger.dart';
import '../services/firebase/constants.dart';

class ParsedDepositoryFood {
  final String uuid;
  final String name;
  final String description;
  final double calories;
  final double measurementValue;
  final String measurementType;
  final double price;
  final String currency;
  final int? version;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final bool isHardDeleted;

  const ParsedDepositoryFood({
    required this.uuid,
    required this.name,
    required this.description,
    required this.calories,
    required this.measurementValue,
    required this.measurementType,
    required this.price,
    required this.currency,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
    required this.isHardDeleted,
  });
}

class ParsedConsumedFood {
  final String uuid;
  final String? depositoryFoodId;
  final String name;
  final String description;
  final double quantity;
  final double calories;
  final double measurementValue;
  final String measurementType;
  final double price;
  final String currency;
  final int? version;
  final DateTime consumedAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final bool isHardDeleted;

  const ParsedConsumedFood({
    required this.uuid,
    required this.depositoryFoodId,
    required this.name,
    required this.description,
    required this.quantity,
    required this.calories,
    required this.measurementValue,
    required this.measurementType,
    required this.price,
    required this.currency,
    required this.version,
    required this.consumedAt,
    required this.updatedAt,
    required this.deletedAt,
    required this.isHardDeleted,
  });
}

/// Centralized pure-Dart mapper for parsing and serializing food payloads
/// between Firestore documents and local Drift DAOs.
class FoodCloudMapper {
  FoodCloudMapper._();

  static const int maxNameLength = 255;
  static const String defaultMeasurementType = 'g';
  static const String defaultCurrency = '₹';

  static Map<String, dynamic> toFoodStatsMap({
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
  }) {
    return {
      FirestoreConstants.fieldCalories: calories,
      FirestoreConstants.fieldMeasurementValue: measurementValue,
      FirestoreConstants.fieldMeasurementType: measurementType,
      FirestoreConstants.fieldPrice: price,
      FirestoreConstants.fieldCurrency: currency,
    };
  }

  /// Resolves the canonical remote recency timestamp for last-write-wins checks.
  /// Prefers Firestore's server-assigned `lastUpdatedAt` over client `updatedAt`
  /// to reduce cross-device clock skew.
  static DateTime? parseEffectiveUpdatedAt(Map<String, dynamic> data) {
    return TimestampHelper.parseToDateTime(
      data[FirestoreConstants.fieldLastUpdatedAt] ??
          data[FirestoreConstants.fieldUpdatedAt],
    );
  }

  static int? parseVersion(Map<String, dynamic> data) {
    final raw = data[FirestoreConstants.fieldVersion];
    return raw is num ? raw.toInt() : null;
  }

  static String? _resolveUuid(Map<String, dynamic> data, String? fallbackId) {
    final raw = fallbackId ??
        data[FirestoreConstants.fieldId] as String? ??
        data[FirestoreConstants.fieldUuid] as String?;
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  static Map<String, dynamic>? _foodStats(Map<String, dynamic> data) {
    final raw = data[FirestoreConstants.fieldFoodStats];
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  static String _sanitizeName(
    String rawName, {
    required String uuid,
    required String context,
  }) {
    final trimmed = rawName.trim();
    if (trimmed.length > maxNameLength) {
      AppLogger.w(
        "$context: Truncated remote item name exceeding $maxNameLength chars (uuid: $uuid)",
      );
      return trimmed.substring(0, maxNameLength);
    }
    return trimmed;
  }

  static ParsedDepositoryFood? parseDepositoryFood(
    Map<String, dynamic> data, {
    String? fallbackId,
    bool skipEmptyName = true,
    String logContext = 'FoodCloudMapper',
  }) {
    final uuid = _resolveUuid(data, fallbackId);
    if (uuid == null) return null;

    final isHardDeleted =
        data[FirestoreConstants.fieldIsHardDeleted] as bool? ?? false;
    final deletedAt =
        TimestampHelper.parseToDateTime(data[FirestoreConstants.fieldDeletedAt]);

    final rawName = data[FirestoreConstants.fieldName] as String? ?? '';
    final name = _sanitizeName(rawName, uuid: uuid, context: logContext);
    if (skipEmptyName && !isHardDeleted && name.isEmpty) {
      AppLogger.w(
        "$logContext: Skipping remote depository food with empty name (uuid: $uuid)",
      );
      return null;
    }

    final stats = _foodStats(data);
    final rawCreatedAt = data[FirestoreConstants.fieldTimestamp] ??
        data[FirestoreConstants.fieldCreatedAt] ??
        data[FirestoreConstants.fieldLastUpdatedAt];

    return ParsedDepositoryFood(
      uuid: uuid,
      name: name,
      description: (data[FirestoreConstants.fieldDescription] as String?) ??
          (stats?[FirestoreConstants.fieldDescription] as String?) ??
          '',
      calories: (stats?[FirestoreConstants.fieldCalories] as num?)?.toDouble() ??
          (data[FirestoreConstants.fieldCalories] as num?)?.toDouble() ??
          0.0,
      measurementValue:
          (stats?[FirestoreConstants.fieldMeasurementValue] as num?)?.toDouble() ??
              (stats?[FirestoreConstants.fieldWeight] as num?)?.toDouble() ??
              (data[FirestoreConstants.fieldMeasurementValue] as num?)?.toDouble() ??
              (data[FirestoreConstants.fieldWeight] as num?)?.toDouble() ??
              0.0,
      measurementType:
          (stats?[FirestoreConstants.fieldMeasurementType] as String?) ??
              (data[FirestoreConstants.fieldMeasurementType] as String?) ??
              defaultMeasurementType,
      price: (stats?[FirestoreConstants.fieldPrice] as num?)?.toDouble() ??
          (data[FirestoreConstants.fieldPrice] as num?)?.toDouble() ??
          0.0,
      currency: (stats?[FirestoreConstants.fieldCurrency] as String?) ??
          (data[FirestoreConstants.fieldCurrency] as String?) ??
          defaultCurrency,
      version: parseVersion(data),
      createdAt: TimestampHelper.parseToDateTime(rawCreatedAt),
      updatedAt: parseEffectiveUpdatedAt(data),
      deletedAt: deletedAt,
      isHardDeleted: isHardDeleted,
    );
  }

  static ParsedConsumedFood? parseConsumedFood(
    Map<String, dynamic> data, {
    String? fallbackId,
    bool skipEmptyName = true,
    String logContext = 'FoodCloudMapper',
  }) {
    final uuid = _resolveUuid(data, fallbackId);
    if (uuid == null) return null;

    final isHardDeleted =
        data[FirestoreConstants.fieldIsHardDeleted] as bool? ?? false;
    final deletedAt =
        TimestampHelper.parseToDateTime(data[FirestoreConstants.fieldDeletedAt]);

    final rawName = data[FirestoreConstants.fieldName] as String? ?? '';
    final name = _sanitizeName(rawName, uuid: uuid, context: logContext);
    if (skipEmptyName && !isHardDeleted && deletedAt == null && name.isEmpty) {
      AppLogger.w(
        "$logContext: Skipping remote consumed item with empty name (uuid: $uuid)",
      );
      return null;
    }

    final stats = _foodStats(data);
    final rawConsumedAt = data[FirestoreConstants.fieldConsumedAt] ??
        data[FirestoreConstants.fieldTimestamp] ??
        data[FirestoreConstants.fieldCreatedAt] ??
        data[FirestoreConstants.fieldLastUpdatedAt];

    return ParsedConsumedFood(
      uuid: uuid,
      depositoryFoodId: data[FirestoreConstants.fieldDepositoryFoodId] as String? ??
          data[FirestoreConstants.fieldGlobalFoodId] as String?,
      name: name,
      description: (data[FirestoreConstants.fieldDescription] as String?) ??
          (stats?[FirestoreConstants.fieldDescription] as String?) ??
          '',
      quantity: (data[FirestoreConstants.fieldQuantity] as num?)?.toDouble() ??
          (data[FirestoreConstants.fieldCount] as num?)?.toDouble() ??
          1.0,
      calories: (stats?[FirestoreConstants.fieldCalories] as num?)?.toDouble() ??
          (data[FirestoreConstants.fieldCalories] as num?)?.toDouble() ??
          0.0,
      measurementValue:
          (stats?[FirestoreConstants.fieldMeasurementValue] as num?)?.toDouble() ??
              (stats?[FirestoreConstants.fieldWeight] as num?)?.toDouble() ??
              (data[FirestoreConstants.fieldMeasurementValue] as num?)?.toDouble() ??
              (data[FirestoreConstants.fieldWeight] as num?)?.toDouble() ??
              0.0,
      measurementType:
          (stats?[FirestoreConstants.fieldMeasurementType] as String?) ??
              (data[FirestoreConstants.fieldMeasurementType] as String?) ??
              defaultMeasurementType,
      price: (stats?[FirestoreConstants.fieldPrice] as num?)?.toDouble() ??
          (data[FirestoreConstants.fieldPrice] as num?)?.toDouble() ??
          0.0,
      currency: (stats?[FirestoreConstants.fieldCurrency] as String?) ??
          (data[FirestoreConstants.fieldCurrency] as String?) ??
          defaultCurrency,
      version: parseVersion(data),
      consumedAt: TimestampHelper.parseToDateTime(rawConsumedAt) ?? DateTime.now(),
      updatedAt: parseEffectiveUpdatedAt(data),
      deletedAt: deletedAt,
      isHardDeleted: isHardDeleted,
    );
  }
}
