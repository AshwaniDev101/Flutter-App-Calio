import 'package:flutter/foundation.dart';

import '../../database/shared_preference/calorie_preferences.dart';
import '../helpers/timestamp_helper.dart';

/// User-scoped calorie calculator profile and bar preferences synced as JSON.
@immutable
class UserSettings {
  static const int currentSchemaVersion = 1;

  final bool isMale;
  final double weightKg;
  final double heightCm;
  final double ageYears;
  final int activityIndex;
  final double deficitKcal;
  final bool useRecommendedThresholds;
  final bool relativeTickSpacing;

  final DateTime updatedAt;
  final int updateCounter;
  final bool isCloudSynced;

  UserSettings({
    this.isMale = true,
    this.weightKg = 100.0,
    this.heightCm = 180.0,
    this.ageYears = 29.0,
    this.activityIndex = 0,
    this.deficitKcal = 500.0,
    this.useRecommendedThresholds = true,
    this.relativeTickSpacing = true,
    DateTime? updatedAt,
    this.updateCounter = 0,
    this.isCloudSynced = true,
  }) : updatedAt =
            (updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true))
                .toUtc();

  factory UserSettings.defaults() => UserSettings();

  CalorieCalculatorSettings toCalculatorSettings({double? sampleIntakeKcal}) {
    return CalorieCalculatorSettings(
      isMale: isMale,
      weightKg: weightKg,
      heightCm: heightCm,
      ageYears: ageYears,
      activityIndex: activityIndex,
      deficitKcal: deficitKcal,
      useRecommendedThresholds: useRecommendedThresholds,
      sampleIntakeKcal: sampleIntakeKcal,
    );
  }

  /// Serializes to JSON for local disk storage or backup export.
  Map<String, dynamic> toJson({bool includeSyncState = true}) {
    return {
      'version': currentSchemaVersion,
      'isMale': isMale,
      'weightKg': weightKg,
      'heightCm': heightCm,
      'ageYears': ageYears,
      'activityIndex': activityIndex,
      'deficitKcal': deficitKcal,
      'useRecommendedThresholds': useRecommendedThresholds,
      'relativeTickSpacing': relativeTickSpacing,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'updateCounter': updateCounter,
      if (includeSyncState) 'isCloudSynced': isCloudSynced,
    };
  }

  static double _parseFiniteDouble(dynamic value, double fallback) {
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

  static int _parseSafeInt(dynamic value, int fallback) {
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

  static bool _parseSafeBool(dynamic value, bool fallback) {
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return fallback;
  }

  factory UserSettings.fromJson(
    Map<String, dynamic> json, {
    int maxActivityIndex = 4,
    bool? overrideIsCloudSynced,
  }) {
    final defaults = UserSettings.defaults();

    final rawWeight = _parseFiniteDouble(json['weightKg'], defaults.weightKg);
    final rawHeight = _parseFiniteDouble(json['heightCm'], defaults.heightCm);
    final rawAge = _parseFiniteDouble(json['ageYears'], defaults.ageYears);
    final rawActivity =
        _parseSafeInt(json['activityIndex'], defaults.activityIndex);
    final rawDeficit =
        _parseFiniteDouble(json['deficitKcal'], defaults.deficitKcal);

    final parsedUpdatedAt =
        TimestampHelper.parseToDateTime(json['updatedAt'])?.toUtc() ??
            TimestampHelper.parseToDateTime(json['lastUpdatedAt'])?.toUtc() ??
            defaults.updatedAt;

    final parsedCounter =
        _parseSafeInt(json['updateCounter'], defaults.updateCounter);

    return UserSettings(
      isMale: _parseSafeBool(json['isMale'], defaults.isMale),
      weightKg: rawWeight.clamp(25.0, 250.0).toDouble(),
      heightCm: rawHeight.clamp(100.0, 250.0).toDouble(),
      ageYears: rawAge.clamp(10.0, 110.0).toDouble(),
      activityIndex: rawActivity.clamp(0, maxActivityIndex),
      deficitKcal: rawDeficit.clamp(-1000.0, 1500.0).toDouble(),
      useRecommendedThresholds: _parseSafeBool(
        json['useRecommendedThresholds'],
        defaults.useRecommendedThresholds,
      ),
      relativeTickSpacing: _parseSafeBool(
        json['relativeTickSpacing'],
        defaults.relativeTickSpacing,
      ),
      updatedAt: parsedUpdatedAt,
      updateCounter: parsedCounter < 0 ? 0 : parsedCounter,
      isCloudSynced: overrideIsCloudSynced ??
          _parseSafeBool(json['isCloudSynced'], defaults.isCloudSynced),
    );
  }

  UserSettings copyWith({
    bool? isMale,
    double? weightKg,
    double? heightCm,
    double? ageYears,
    int? activityIndex,
    double? deficitKcal,
    bool? useRecommendedThresholds,
    bool? relativeTickSpacing,
    DateTime? updatedAt,
    int? updateCounter,
    bool? isCloudSynced,
  }) {
    return UserSettings(
      isMale: isMale ?? this.isMale,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      ageYears: ageYears ?? this.ageYears,
      activityIndex: activityIndex ?? this.activityIndex,
      deficitKcal: deficitKcal ?? this.deficitKcal,
      useRecommendedThresholds:
          useRecommendedThresholds ?? this.useRecommendedThresholds,
      relativeTickSpacing: relativeTickSpacing ?? this.relativeTickSpacing,
      updatedAt: updatedAt ?? this.updatedAt,
      updateCounter: updateCounter ?? this.updateCounter,
      isCloudSynced: isCloudSynced ?? this.isCloudSynced,
    );
  }

  bool contentEquals(UserSettings other) {
    return isMale == other.isMale &&
        weightKg == other.weightKg &&
        heightCm == other.heightCm &&
        ageYears == other.ageYears &&
        activityIndex == other.activityIndex &&
        deficitKcal == other.deficitKcal &&
        useRecommendedThresholds == other.useRecommendedThresholds &&
        relativeTickSpacing == other.relativeTickSpacing;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserSettings &&
        contentEquals(other) &&
        updatedAt == other.updatedAt &&
        updateCounter == other.updateCounter &&
        isCloudSynced == other.isCloudSynced;
  }

  @override
  int get hashCode => Object.hash(
        isMale,
        weightKg,
        heightCm,
        ageYears,
        activityIndex,
        deficitKcal,
        useRecommendedThresholds,
        relativeTickSpacing,
        updatedAt,
        updateCounter,
        isCloudSynced,
      );
}
