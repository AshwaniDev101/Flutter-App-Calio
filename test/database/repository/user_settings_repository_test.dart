import 'dart:convert';
import 'dart:io';

import 'package:calio/core/config/calorie_config.dart';
import 'package:calio/core/config/user_settings.dart';
import 'package:calio/database/repository/user_settings_repository.dart';
import 'package:calio/database/shared_preference/calorie_preferences.dart';
import 'package:calio/features/import_exporter/data/backup_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('UserSettings model', () {
    test('toJson and fromJson round-trip with clamping and defaults', () {
      final now = DateTime.utc(2026, 5, 1, 12, 30);
      final settings = UserSettings(
        isMale: false,
        weightKg: 72.5,
        heightCm: 168.0,
        ageYears: 31.0,
        activityIndex: 3,
        deficitKcal: 350.0,
        useRecommendedThresholds: false,
        relativeTickSpacing: false,
        updatedAt: now,
        updateCounter: 4,
        isCloudSynced: false,
      );

      final json = settings.toJson();
      final decoded = UserSettings.fromJson(json);

      expect(decoded, equals(settings));

      final clamped = UserSettings.fromJson({
        'weightKg': 999,
        'heightCm': 10,
        'ageYears': 200,
        'activityIndex': 99,
        'deficitKcal': -9999,
      });
      expect(clamped.weightKg, 250.0);
      expect(clamped.heightCm, 100.0);
      expect(clamped.ageYears, 110.0);
      expect(clamped.activityIndex, 4);
      expect(clamped.deficitKcal, -1000.0);
    });
  });

  group('UserSettingsRepository disk & migration', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('calio_user_settings_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('clean install initializes untouched defaults ready to pull from cloud', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final repo = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectoryPath: tempDir.path,
      );

      final settings = repo.getSettings();
      expect(settings.updateCounter, 0);
      expect(settings.isCloudSynced, isTrue);
      expect(settings.useRecommendedThresholds, isTrue);
      expect(File('${tempDir.path}/user_settings.json').existsSync(), isTrue);
    });

    test('migrates legacy SharedPreferences keys and marks pending cloud push', () async {
      SharedPreferences.setMockInitialValues({
        'calc_is_male': false,
        'calc_weight_kg': 64.0,
        'calc_height_cm': 165.0,
        'calc_age_years': 26.0,
        'calc_activity_idx': 2,
        'calc_deficit_kcal': 250.0,
        'calc_use_recommended': false,
        'relative_tick_spacing': false,
      });
      final prefs = await SharedPreferences.getInstance();

      final repo = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectoryPath: tempDir.path,
      );

      final settings = repo.getSettings();
      expect(settings.isMale, isFalse);
      expect(settings.weightKg, 64.0);
      expect(settings.heightCm, 165.0);
      expect(settings.ageYears, 26.0);
      expect(settings.activityIndex, 2);
      expect(settings.deficitKcal, 250.0);
      expect(settings.useRecommendedThresholds, isFalse);
      expect(settings.relativeTickSpacing, isFalse);
      expect(settings.updateCounter, 1);
      expect(settings.isCloudSynced, isFalse);

      // Re-opening reads persisted JSON file directly
      final reopened = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectoryPath: tempDir.path,
      );
      expect(reopened.getSettings(), equals(settings));
    });

    test('saveSettings, markAsCloudSynced race guard, and upsertFromCloud conflict rules', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final repo = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectoryPath: tempDir.path,
      );

      // 1. Untouched fresh device accepts remote settings
      final remoteTime = DateTime.utc(2026, 6, 1, 10, 0);
      final acceptedOnFresh = await repo.upsertFromCloud({
        'isMale': false,
        'weightKg': 58.0,
        'heightCm': 162.0,
        'ageYears': 27.0,
        'activityIndex': 3,
        'deficitKcal': 300.0,
        'useRecommendedThresholds': true,
        'relativeTickSpacing': false,
        'updatedAt': remoteTime.toIso8601String(),
        'updateCounter': 5,
      });
      expect(acceptedOnFresh, isTrue);
      expect(repo.getSettings().weightKg, 58.0);
      expect(repo.getSettings().isCloudSynced, isTrue);
      expect(repo.getSettings().updateCounter, 5);
      expect(CaloriePreferences(prefs).relativeTickSpacing, isFalse);

      // 2. Local edit marks dirty and increments counter
      final saved = await repo.updateSettings((s) => s.copyWith(weightKg: 60.0));
      expect(saved.updateCounter, 6);
      expect(saved.isCloudSynced, isFalse);

      // Stale counter cannot mark synced
      await repo.markAsCloudSynced(5);
      expect(repo.getSettings().isCloudSynced, isFalse);

      // Older remote edit loses to newer dirty local state (LWW)
      final blockedOlderRemote = await repo.upsertFromCloud({
        'weightKg': 99.0,
        'updateCounter': 99,
        'updatedAt': DateTime.utc(2020, 1, 1).toIso8601String(),
      });
      expect(blockedOlderRemote, isFalse);
      expect(repo.getSettings().weightKg, 60.0);
      expect(repo.getSettings().isCloudSynced, isFalse);

      // Matching counter marks synced
      await repo.markAsCloudSynced(6);
      expect(repo.getSettings().isCloudSynced, isTrue);

      // Local dirty edit followed by a newer remote server timestamp -> remote wins LWW
      await repo.updateSettings((s) => s.copyWith(weightKg: 60.5));
      expect(repo.getSettings().isCloudSynced, isFalse);

      final remoteWins = await repo.upsertFromCloud({
        'weightKg': 61.5,
        'activityIndex': 4,
        'updateCounter': 7,
        'updatedAt': DateTime.utc(2020, 1, 1).toIso8601String(),
        'lastUpdatedAt': DateTime.utc(2030, 1, 1).toIso8601String(),
      });
      expect(remoteWins, isTrue);
      expect(repo.getSettings().weightKg, 61.5);
      expect(repo.getSettings().activityIndex, 4);
      expect(repo.getSettings().isCloudSynced, isTrue);

      // resetToDefaults restores clean initial settings
      final reset = await repo.resetToDefaults();
      expect(reset.updateCounter, 0);
      expect(reset.isCloudSynced, isTrue);
      expect(reset.weightKg, UserSettings.defaults().weightKg);
    });

    test('restoreFromBackup updates repository and BackupUtils inspects userSettings', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final repo = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectoryPath: tempDir.path,
      );

      final backupJson = jsonEncode({
        'version': 1,
        'appName': 'Calio',
        'exportedAt': DateTime.utc(2026, 6, 2).toIso8601String(),
        'globalFoods': [],
        'consumedFoodHistory': [],
        'userSettings': {
          'isMale': false,
          'weightKg': 55.0,
          'heightCm': 160.0,
          'ageYears': 24.0,
          'activityIndex': 1,
          'deficitKcal': 200.0,
          'useRecommendedThresholds': false,
          'relativeTickSpacing': false,
        },
      });

      final preview = BackupUtils.inspectBackupFile(backupJson, 'json');
      expect(preview.hasUserSettings, isTrue);

      final restored = await repo.restoreFromBackup(preview.rawUserSettings!);
      expect(restored.weightKg, 55.0);
      expect(restored.isMale, isFalse);
      expect(restored.isCloudSynced, isFalse);
      expect(restored.updateCounter, greaterThanOrEqualTo(1));
    });

    test('userSettingsProvider refreshes lifestyle and spacing providers when updated', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = await UserSettingsRepository.init(
        prefs: prefs,
        overrideDirectoryPath: tempDir.path,
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userSettingsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(lifestyleLabelProvider), 'Sedentary');
      expect(container.read(relativeTickSpacingProvider), isTrue);

      await repo.upsertFromCloud({
        'activityIndex': 3,
        'relativeTickSpacing': false,
        'updateCounter': 2,
        'updatedAt': DateTime.utc(2026, 7, 1).toIso8601String(),
      });
      container.read(userSettingsProvider.notifier).refreshFromRepository();

      expect(container.read(lifestyleLabelProvider), 'Very Active');
      expect(container.read(relativeTickSpacingProvider), isFalse);
    });
  });
}
