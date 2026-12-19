import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/calorie_config.dart';
import '../../../../core/helpers/timestamp_helper.dart';
import '../../../../core/utils/logger.dart';
import '../../../../database/services/firebase/constants.dart';
import '../../../../database/services/firebase/firestore_user_settings_service.dart';
import 'cloud_entity_processor.dart';

final cloudUserSettingsProcessorProvider =
    Provider<CloudUserSettingsProcessor>((ref) {
  return CloudUserSettingsProcessor(ref);
});

class CloudUserSettingsProcessor extends CloudEntityProcessor {
  CloudUserSettingsProcessor(super.ref);

  @override
  String get entityName => 'user_settings';

  @override
  String get collectionName => FirestoreConstants.colSettings;

  @override
  int get dependencyLevel => 0;

  @override
  Future<PushResult> pushPendingChanges() async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return (pushedCount: 0, failedCount: 0, lastError: null);

    final repo = ref.read(userSettingsRepositoryProvider);
    final settings = repo.getSettings();
    if (settings.isCloudSynced || settings.updateCounter == 0) {
      return (pushedCount: 0, failedCount: 0, lastError: null);
    }

    await FirestoreUserSettingsService.instance.pushUserSettings(settings);
    if (FirebaseAuth.instance.currentUser?.uid != syncUid) {
      return (pushedCount: 0, failedCount: 0, lastError: null);
    }
    await repo.markAsCloudSynced(settings.updateCounter);
    ref.read(userSettingsProvider.notifier).refreshFromRepository();

    AppLogger.d(
      'CloudUserSettingsProcessor: Pushed user settings (counter=${settings.updateCounter}) to cloud.',
    );
    return (pushedCount: 1, failedCount: 0, lastError: null);
  }

  @override
  Future<PullResult> pullRemoteChanges(int lastSyncTime) async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return (pulledCount: 0, maxServerTimestampMs: null);

    final data =
        await FirestoreUserSettingsService.instance.getRemoteUserSettings();
    if (data == null || FirebaseAuth.instance.currentUser?.uid != syncUid) {
      return (pulledCount: 0, maxServerTimestampMs: null);
    }

    final serverDt =
        TimestampHelper.parseToDateTime(data[FirestoreConstants.fieldLastUpdatedAt]);
    final changed = await _applyIncoming(data);
    AppLogger.d(
      'CloudUserSettingsProcessor: Pulled remote user settings (changed: $changed).',
    );
    return (
      pulledCount: changed ? 1 : 0,
      maxServerTimestampMs: serverDt?.millisecondsSinceEpoch,
    );
  }

  @override
  Future<void> processIncomingCloudItem(Map<String, dynamic> data) async {
    try {
      await _applyIncoming(data);
    } catch (e, st) {
      AppLogger.e(
        'CloudUserSettingsProcessor: Error processing incoming user settings',
        error: e,
        stack: st,
      );
    }
  }

  Future<bool> _applyIncoming(Map<String, dynamic> data) async {
    final repo = ref.read(userSettingsRepositoryProvider);
    final changed = await repo.upsertFromCloud(data);
    if (changed) {
      ref.read(userSettingsProvider.notifier).refreshFromRepository();
    }
    return changed;
  }
}
