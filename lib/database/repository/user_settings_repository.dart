import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/user_settings.dart';
import '../../core/helpers/local_file_io/local_file_io.dart';
import '../../core/helpers/timestamp_helper.dart';
import '../../core/utils/logger.dart';
import '../shared_preference/calorie_preferences.dart';

/// Repository managing [UserSettings] persisted as JSON (`user_settings.json`),
/// with one-time migration from legacy [CaloriePreferences] and SharedPreferences
/// fallback for Web / headless tests.
class UserSettingsRepository {
  static const String _fileName = 'user_settings.json';
  static const String _prefsJsonKey = 'user_settings_json';

  final SharedPreferences? _prefs;
  final int _maxActivityIndex;
  LocalFileStore? _settingsFile;
  UserSettings _current;

  UserSettingsRepository._({
    SharedPreferences? prefs,
    LocalFileStore? settingsFile,
    required UserSettings initial,
    int maxActivityIndex = 4,
  })  : _prefs = prefs,
        _settingsFile = settingsFile,
        _current = initial,
        _maxActivityIndex = maxActivityIndex;

  /// Synchronous constructor for fallback / test environments without disk I/O.
  factory UserSettingsRepository.fromPrefs({
    SharedPreferences? prefs,
    int maxActivityIndex = 4,
  }) {
    final initial = _loadOrMigrateFromPrefs(
      prefs,
      maxActivityIndex: maxActivityIndex,
    );
    return UserSettingsRepository._(
      prefs: prefs,
      initial: initial,
      maxActivityIndex: maxActivityIndex,
    );
  }

  /// Initializes the repository from `user_settings.json` (or migrates from
  /// [SharedPreferences] on first run).
  static Future<UserSettingsRepository> init({
    SharedPreferences? prefs,
    String? overrideDirectoryPath,
    int maxActivityIndex = 4,
  }) async {
    if (kIsWeb) {
      final repo = UserSettingsRepository.fromPrefs(
        prefs: prefs,
        maxActivityIndex: maxActivityIndex,
      );
      await repo._persist();
      return repo;
    }

    LocalFileStore? file;
    try {
      file = await createLocalFileStore(
        _fileName,
        overrideDirectoryPath: overrideDirectoryPath,
      );
    } catch (e, st) {
      AppLogger.w(
        'UserSettingsRepository: Failed to resolve support directory, falling back to prefs/memory: $e',
      );
      AppLogger.t(st.toString());
    }

    UserSettings initial;
    bool needsWrite = false;

    if (file != null && await file.exists()) {
      try {
        final content = await file.readAsString();
        final decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          initial = UserSettings.fromJson(
            decoded,
            maxActivityIndex: maxActivityIndex,
          );
          AppLogger.d('UserSettingsRepository: Loaded user settings from $_fileName.');
        } else {
          throw const FormatException('Root JSON is not a map');
        }
      } catch (e, st) {
        AppLogger.e(
          'UserSettingsRepository: Corrupt $_fileName, falling back to prefs/defaults.',
          error: e,
          stack: st,
        );
        initial = _loadOrMigrateFromPrefs(
          prefs,
          maxActivityIndex: maxActivityIndex,
        );
        needsWrite = true;
      }
    } else {
      initial = _loadOrMigrateFromPrefs(
        prefs,
        maxActivityIndex: maxActivityIndex,
      );
      needsWrite = true;
    }

    final repo = UserSettingsRepository._(
      prefs: prefs,
      settingsFile: file,
      initial: initial,
      maxActivityIndex: maxActivityIndex,
    );

    if (needsWrite) {
      await repo._persist();
    }

    return repo;
  }

  static UserSettings _loadOrMigrateFromPrefs(
    SharedPreferences? prefs, {
    required int maxActivityIndex,
  }) {
    if (prefs == null) {
      return UserSettings.defaults();
    }

    final jsonStr = prefs.getString(_prefsJsonKey);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr);
        if (decoded is Map<String, dynamic>) {
          return UserSettings.fromJson(
            decoded,
            maxActivityIndex: maxActivityIndex,
          );
        }
      } catch (e) {
        AppLogger.t('UserSettingsRepository: Failed to parse cached $_prefsJsonKey JSON: $e');
      }
    }

    final calPrefs = CaloriePreferences(prefs);
    if (calPrefs.hasLegacyCalculatorOrSpacingKeys) {
      final legacy = calPrefs.loadCalculatorSettings(
        maxActivityIndex: maxActivityIndex,
      );
      AppLogger.d(
        'UserSettingsRepository: Migrated legacy SharedPreferences calculator settings to UserSettings.',
      );
      return UserSettings(
        isMale: legacy.isMale,
        weightKg: legacy.weightKg,
        heightCm: legacy.heightCm,
        ageYears: legacy.ageYears,
        activityIndex: legacy.activityIndex,
        deficitKcal: legacy.deficitKcal,
        useRecommendedThresholds: legacy.useRecommendedThresholds,
        relativeTickSpacing: calPrefs.relativeTickSpacing,
        updatedAt: DateTime.now().toUtc(),
        updateCounter: 1,
        isCloudSynced: false,
      );
    }

    return UserSettings.defaults();
  }

  UserSettings getSettings() => _current;

  /// Persists local user edits and marks them pending cloud sync.
  Future<UserSettings> saveSettings(
    UserSettings next, {
    bool mirrorToPrefs = true,
  }) async {
    if (_current.updateCounter > 0 && next.contentEquals(_current)) {
      return _current;
    }

    final updated = next.copyWith(
      updatedAt: DateTime.now().toUtc(),
      updateCounter: _current.updateCounter + 1,
      isCloudSynced: false,
    );

    _current = updated;
    await _persist();
    if (mirrorToPrefs) {
      await _mirrorToPrefs(updated);
    }
    return _current;
  }

  Future<UserSettings> updateSettings(
    UserSettings Function(UserSettings current) transform, {
    bool mirrorToPrefs = true,
  }) {
    return saveSettings(transform(_current), mirrorToPrefs: mirrorToPrefs);
  }

  /// Marks settings as synced only if [expectedCounter] still matches the current version.
  Future<void> markAsCloudSynced(int expectedCounter) async {
    if (_current.isCloudSynced || _current.updateCounter != expectedCounter) {
      return;
    }
    _current = _current.copyWith(isCloudSynced: true);
    await _persist();
  }

  /// Merges incoming Firestore settings using Last-Write-Wins (preferring
  /// server `lastUpdatedAt` when available over client `updatedAt`).
  Future<bool> upsertFromCloud(Map<String, dynamic> data) async {
    final incoming = UserSettings.fromJson(
      data,
      maxActivityIndex: _maxActivityIndex,
      overrideIsCloudSynced: true,
    );

    final serverTimestamp =
        TimestampHelper.parseToDateTime(data['lastUpdatedAt'])?.toUtc();
    final effectiveIncomingUpdatedAt = serverTimestamp ?? incoming.updatedAt;

    if (!_current.isCloudSynced && _current.updateCounter > 0) {
      if (!effectiveIncomingUpdatedAt.isAfter(_current.updatedAt)) {
        AppLogger.d(
          'UserSettingsRepository: Kept local pending settings (local: ${_current.updatedAt} >= remote: $effectiveIncomingUpdatedAt).',
        );
        return false;
      }
      AppLogger.d(
        'UserSettingsRepository: Remote wins LWW over local pending settings (remote: $effectiveIncomingUpdatedAt > local: ${_current.updatedAt}).',
      );
      final contentChanged = !incoming.contentEquals(_current);
      _current = incoming.copyWith(
        updatedAt: effectiveIncomingUpdatedAt,
        updateCounter: math.max(_current.updateCounter, incoming.updateCounter),
        isCloudSynced: true,
      );
      await _persist();
      await _mirrorToPrefs(_current);
      return contentChanged;
    }

    final isFreshUntouchedLocal =
        _current.updateCounter == 0 &&
            (incoming.updateCounter > 0 ||
                effectiveIncomingUpdatedAt.isAfter(_current.updatedAt));
    final isNewerCounter = incoming.updateCounter > _current.updateCounter;
    final isNewerTimestamp =
        effectiveIncomingUpdatedAt.isAfter(_current.updatedAt);

    if (!isFreshUntouchedLocal && !isNewerCounter && !isNewerTimestamp) {
      return false;
    }

    final contentChanged = !incoming.contentEquals(_current);
    _current = incoming.copyWith(
      updatedAt: effectiveIncomingUpdatedAt,
      updateCounter: math.max(_current.updateCounter, incoming.updateCounter),
      isCloudSynced: true,
    );
    await _persist();
    await _mirrorToPrefs(_current);
    AppLogger.d(
      'UserSettingsRepository: Merged cloud user settings (counter=${_current.updateCounter}, contentChanged=$contentChanged).',
    );
    return contentChanged;
  }

  /// Resets settings to clean defaults (e.g. when wiping local data on account switch).
  Future<UserSettings> resetToDefaults() async {
    _current = UserSettings.defaults();
    await _persist();
    await _mirrorToPrefs(_current);
    final prefs = _prefs;
    if (prefs != null) {
      await CaloriePreferences(prefs).setPendingReplaceAllGoalHistory(false);
    }
    return _current;
  }

  /// Restores user settings from a JSON backup and marks them pending sync.
  Future<UserSettings> restoreFromBackup(Map<String, dynamic> json) async {
    final parsed = UserSettings.fromJson(
      json,
      maxActivityIndex: _maxActivityIndex,
    );
    final restored = parsed.copyWith(
      updatedAt: DateTime.now().toUtc(),
      updateCounter: math.max(_current.updateCounter + 1, 1),
      isCloudSynced: false,
    );
    _current = restored;
    await _persist();
    await _mirrorToPrefs(restored);
    return _current;
  }

  Future<void> _persist() async {
    final jsonString =
        const JsonEncoder.withIndent('  ').convert(_current.toJson());

    final file = _settingsFile;
    if (file != null) {
      try {
        await file.writeAsString(jsonString);
      } catch (e, st) {
        AppLogger.e(
          'UserSettingsRepository: Failed to write $_fileName',
          error: e,
          stack: st,
        );
      }
    }

    final prefs = _prefs;
    if (prefs != null && (kIsWeb || file == null)) {
      try {
        await prefs.setString(_prefsJsonKey, jsonString);
      } catch (e, st) {
        AppLogger.e(
          'UserSettingsRepository: Failed to write prefs JSON fallback',
          error: e,
          stack: st,
        );
      }
    }
  }

  Future<void> _mirrorToPrefs(UserSettings settings) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final calPrefs = CaloriePreferences(prefs);
    await calPrefs.saveCalculatorSettings(settings.toCalculatorSettings());
    await calPrefs.setRelativeTickSpacing(settings.relativeTickSpacing);
  }
}
