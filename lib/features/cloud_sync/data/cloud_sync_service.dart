import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/calorie_config.dart';
import '../../../../core/helpers/timestamp_helper.dart';
import '../../../../core/sync/sync_status.dart';
import '../../../../core/utils/logger.dart';
import '../../../../database/drift/calorie_goal_history/calorie_goal_history_dao.dart';
import '../../../../database/drift/consumed_food_history/consumed_food_history_dao.dart';
import '../../../../database/drift/depository_foods/depository_foods_dao.dart';
import '../../../../database/firebase/auth/firebase_provider.dart';
import '../../../../database/services/firebase/constants.dart';
import '../../../../database/services/firebase/firestore_calorie_goal_history_service.dart';
import '../../../../database/services/firebase/firestore_consumed_diet_food_service.dart';
import '../../../../database/services/firebase/firestore_depository_diet_food_service.dart';
import '../../../../database/services/firebase/firestore_user_settings_service.dart';
import '../../../../database/shared_preference/sync_preferences.dart';
import 'processors/cloud_calorie_goal_processor.dart';
import 'processors/cloud_consumed_food_processor.dart';
import 'processors/cloud_depository_food_processor.dart';
import 'processors/cloud_entity_processor.dart';
import 'processors/cloud_user_settings_processor.dart';

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  final service = CloudSyncService(ref);
  ref.onDispose(service.stop);
  return service;
});

class CloudSyncService {
  static const List<Duration> _backoffSteps = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 45),
    Duration(minutes: 2),
    Duration(minutes: 5),
  ];

  final Ref ref;
  bool _isRunning = false;
  bool _isSyncing = false;
  bool _pendingResync = false;
  bool _pendingPullRemote = false;
  bool _pendingForceFullPull = false;
  bool _hasCompletedInitialPull = false;
  int _syncGeneration = 0;
  int _retryAttempt = 0;
  Timer? _retryTimer;

  StreamSubscription<List<DocumentSnapshot<Map<String, dynamic>>>>? _depositoryFoodSubscription;
  StreamSubscription<List<DocumentSnapshot<Map<String, dynamic>>>>? _consumedFoodSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _calorieGoalSubscription;
  StreamSubscription<Map<String, dynamic>>? _userSettingsSubscription;

  bool get isRunning => _isRunning;

  List<CloudEntityProcessor> get _processors => [
        ref.read(cloudUserSettingsProcessorProvider),
        ref.read(cloudDepositoryFoodProcessorProvider),
        ref.read(cloudConsumedFoodProcessorProvider),
        ref.read(cloudCalorieGoalProcessorProvider),
      ];

  CloudSyncService(this.ref);

  /// Computes the exponential backoff delay for retry [attempt] (0-indexed).
  static Duration backoffDelayForAttempt(int attempt) {
    final idx = math.max(0, math.min(attempt, _backoffSteps.length - 1));
    return _backoffSteps[idx];
  }

  void start({bool forceFullPull = false}) {
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    if (currentUser == null) {
      AppLogger.d("CloudSyncService: No authenticated user. Engine will not start.");
      stop();
      return;
    }
    if (_isRunning) {
      _cancelSubscriptions();
    }
    _syncGeneration++;
    _isRunning = true;
    _hasCompletedInitialPull = false;
    _cancelRetry();
    _retryAttempt = 0;

    final prefs = ref.read(sharedPreferencesProvider);
    final syncPrefs = prefs != null ? SyncPreferences(prefs) : null;
    final lastSuccessMs = syncPrefs?.getLastSuccessfulSyncMs(currentUser.uid) ?? 0;
    ref.read(syncStatusProvider.notifier).hydrateLastSyncedAt(
          lastSuccessMs > 0 ? DateTime.fromMillisecondsSinceEpoch(lastSuccessMs) : null,
        );

    AppLogger.d("CloudSyncService: Starting CloudSync engine for user: ${currentUser.uid}...");
    _subscribeToRemoteChanges(syncPrefs);
    unawaited(executeFullSync(pullRemote: true, forceFullPull: forceFullPull));
  }

  void stop() {
    _syncGeneration++;
    _cancelSubscriptions();
    _cancelRetry();
    _pendingResync = false;
    _pendingPullRemote = false;
    _pendingForceFullPull = false;
    _hasCompletedInitialPull = false;
    _retryAttempt = 0;
    if (!_isRunning) {
      ref.read(syncStatusProvider.notifier).setPhase(SyncPhase.disabled, clearError: true);
      return;
    }
    _isRunning = false;
    ref.read(syncStatusProvider.notifier).setPhase(SyncPhase.disabled, clearError: true);
    AppLogger.d("CloudSyncService: Stopping CloudSync engine...");
  }

  void resetBackoffAndSync({bool pullRemote = true}) {
    _cancelRetry();
    _retryAttempt = 0;
    unawaited(executeFullSync(pullRemote: pullRemote));
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _scheduleRetry(int syncGen, String syncUid) {
    if (!_isRunning || _retryTimer != null) return;
    final delay = backoffDelayForAttempt(_retryAttempt);
    _retryAttempt = math.min(_retryAttempt + 1, _backoffSteps.length - 1);
    AppLogger.d("CloudSyncService: Scheduling sync retry in ${delay.inSeconds}s (attempt $_retryAttempt).");
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (!_isRunning ||
          _syncGeneration != syncGen ||
          ref.read(firebaseAuthProvider).currentUser?.uid != syncUid) {
        return;
      }
      unawaited(executeFullSync(pullRemote: true));
    });
  }

  void _cancelSubscriptions() {
    _depositoryFoodSubscription?.cancel();
    _depositoryFoodSubscription = null;
    _consumedFoodSubscription?.cancel();
    _consumedFoodSubscription = null;
    _calorieGoalSubscription?.cancel();
    _calorieGoalSubscription = null;
    _userSettingsSubscription?.cancel();
    _userSettingsSubscription = null;
  }

  Future<void> _advanceWatermarkFromData(
    SyncPreferences? syncPrefs,
    String uid,
    String collectionName,
    Map<String, dynamic> data,
  ) async {
    if (syncPrefs == null) return;
    final serverDt = TimestampHelper.parseToDateTime(data[FirestoreConstants.fieldLastUpdatedAt]);
    if (serverDt != null) {
      await syncPrefs.advanceLastSyncTime(uid, collectionName, serverDt.millisecondsSinceEpoch);
    }
  }

  void _subscribeToRemoteChanges(SyncPreferences? syncPrefs) {
    _cancelSubscriptions();
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    if (currentUser == null) return;
    final subUid = currentUser.uid;
    final subGen = _syncGeneration;

    bool isSubStale() =>
        !_isRunning ||
        _syncGeneration != subGen ||
        ref.read(firebaseAuthProvider).currentUser?.uid != subUid;

    final userSettingsProcessor = ref.read(cloudUserSettingsProcessorProvider);
    final depositoryProcessor = ref.read(cloudDepositoryFoodProcessorProvider);
    final consumedProcessor = ref.read(cloudConsumedFoodProcessorProvider);
    final calorieGoalProcessor = ref.read(cloudCalorieGoalProcessorProvider);

    final depCursor = syncPrefs?.getLastSyncTime(subUid, FirestoreConstants.colGlobalFoodList) ?? 0;
    final conCursor = syncPrefs?.getLastSyncTime(subUid, FirestoreConstants.colConsumedList) ?? 0;
    final goalCursor = syncPrefs?.getLastSyncTime(subUid, FirestoreConstants.colCalorieGoalHistory) ?? 0;
    final settingsCursor = syncPrefs?.getLastSyncTime(subUid, FirestoreConstants.colSettings) ?? 0;

    _depositoryFoodSubscription = FirestoreDepositoryDietFoodService.instance
        .watchRemoteChanges(depCursor)
        .listen(
      (docSnapshots) async {
        if (docSnapshots.isEmpty || isSubStale()) return;
        AppLogger.d("CloudSyncService: Realtime update received for depository foods (${docSnapshots.length} items)");
        for (final doc in docSnapshots) {
          if (isSubStale()) break;
          final data = doc.data();
          if (data != null) {
            final copy = Map<String, dynamic>.from(data);
            copy['id'] = doc.id;
            await depositoryProcessor.processIncomingCloudItem(copy);
            await _advanceWatermarkFromData(syncPrefs, subUid, FirestoreConstants.colGlobalFoodList, copy);
          }
        }
      },
      onError: (e, st) {
        AppLogger.e("CloudSyncService: Error in depository food realtime stream", error: e, stack: st);
      },
    );

    _consumedFoodSubscription = FirestoreConsumedDietFoodService.instance
        .watchRemoteChanges(conCursor)
        .listen(
      (docSnapshots) async {
        if (docSnapshots.isEmpty || isSubStale()) return;
        AppLogger.d("CloudSyncService: Realtime update received for consumed foods (${docSnapshots.length} items)");
        for (final doc in docSnapshots) {
          if (isSubStale()) break;
          final data = doc.data();
          if (data != null) {
            final copy = Map<String, dynamic>.from(data);
            copy['id'] = doc.id;
            await consumedProcessor.processIncomingCloudItem(copy);
            await _advanceWatermarkFromData(syncPrefs, subUid, FirestoreConstants.colConsumedList, copy);
          }
        }
      },
      onError: (e, st) {
        AppLogger.e("CloudSyncService: Error in consumed food realtime stream", error: e, stack: st);
      },
    );

    _calorieGoalSubscription = FirestoreCalorieGoalHistoryService.instance
        .watchRemoteChanges(goalCursor)
        .listen(
      (items) async {
        if (items.isEmpty || isSubStale()) return;
        AppLogger.d("CloudSyncService: Realtime update received for calorie goal rules (${items.length} items)");
        for (final item in items) {
          if (isSubStale()) break;
          await calorieGoalProcessor.processIncomingCloudItem(item);
          await _advanceWatermarkFromData(syncPrefs, subUid, FirestoreConstants.colCalorieGoalHistory, item);
        }
      },
      onError: (e, st) {
        AppLogger.e("CloudSyncService: Error in calorie goal history realtime stream", error: e, stack: st);
      },
    );

    _userSettingsSubscription = FirestoreUserSettingsService.instance
        .watchRemoteChanges(settingsCursor)
        .listen(
      (data) async {
        if (isSubStale()) return;
        AppLogger.d("CloudSyncService: Realtime update received for user settings");
        await userSettingsProcessor.processIncomingCloudItem(data);
        await _advanceWatermarkFromData(syncPrefs, subUid, FirestoreConstants.colSettings, data);
      },
      onError: (e, st) {
        AppLogger.e("CloudSyncService: Error in user settings realtime stream", error: e, stack: st);
      },
    );
  }

  Future<int> computePendingCount() async {
    final depCount = (await ref.read(depositoryFoodsDaoProvider).getPendingCloudFoods()).length;
    final conCount = (await ref.read(consumedFoodHistoryDaoProvider).getPendingCloudConsumedFoods()).length;
    final goalCount = (await ref.read(calorieGoalHistoryDaoProvider).getPendingCloudRules()).length;
    final settings = ref.read(userSettingsRepositoryProvider).getSettings();
    final settingsPending = (!settings.isCloudSynced && settings.updateCounter > 0) ? 1 : 0;
    return depCount + conCount + goalCount + settingsPending;
  }

  Future<void> _maybeCompactTombstones(SyncPreferences syncPrefs, String uid) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final lastCompaction = syncPrefs.getLastCompactionMs(uid);
    if (lastCompaction > 0 &&
        nowMs - lastCompaction < SyncPreferences.tombstoneCompactionInterval.inMilliseconds) {
      return;
    }

    final cutoff = DateTime.now().subtract(SyncPreferences.tombstoneTtl);
    try {
      await FirestoreDepositoryDietFoodService.instance.compactExpiredTombstones(cutoff);
      await FirestoreConsumedDietFoodService.instance.compactExpiredTombstones(cutoff);
      await syncPrefs.setLastCompactionMs(uid, nowMs);
    } catch (e, st) {
      // Non-fatal (e.g., if composite index hasn't been created yet).
      AppLogger.w("CloudSyncService: Tombstone compaction skipped: $e", e, st);
    }
  }

  Future<void> executeFullSync({
    bool pullRemote = true,
    bool forceFullPull = false,
  }) async {
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    if (currentUser == null) {
      AppLogger.d("CloudSyncService: No authenticated user. Sync skipped.");
      return;
    }
    if (!_isRunning) return;
    if (_isSyncing) {
      _pendingResync = true;
      _pendingPullRemote = _pendingPullRemote || pullRemote;
      _pendingForceFullPull = _pendingForceFullPull || forceFullPull;
      return;
    }
    _isSyncing = true;
    _cancelRetry();
    final syncUid = currentUser.uid;
    final syncGen = _syncGeneration;
    final shouldPull = pullRemote || !_hasCompletedInitialPull;
    final prefs = ref.read(sharedPreferencesProvider);
    final syncPrefs = prefs != null ? SyncPreferences(prefs) : null;
    final statusNotifier = ref.read(syncStatusProvider.notifier);

    statusNotifier.setPhase(SyncPhase.syncing, clearError: true);
    AppLogger.d(
      "CloudSyncService: Executing sync pipeline (pullRemote: $shouldPull, forceFullPull: $forceFullPull)...",
    );

    bool hadTransientError = false;
    Object? lastError;
    int totalFailedItems = 0;

    try {
      int transferred = 0;
      for (final processor in _processors) {
        if (!_isRunning ||
            _syncGeneration != syncGen ||
            ref.read(firebaseAuthProvider).currentUser?.uid != syncUid) {
          AppLogger.d("CloudSyncService: Sync pipeline aborted due to engine stop or user change.");
          break;
        }
        try {
          int pulled = 0;
          if (shouldPull) {
            final cursorExpired = syncPrefs?.isCursorExpired(syncUid, processor.collectionName) ?? false;
            final lastSyncTime = (forceFullPull || cursorExpired)
                ? 0
                : (syncPrefs?.getLastSyncTime(syncUid, processor.collectionName) ?? 0);

            // True LWW: pull remote changes BEFORE pushing pending local edits so
            // newer remote updates overwrite stale offline edits instead of vice versa.
            final pullRes = await processor.pullRemoteChanges(lastSyncTime);
            pulled = pullRes.pulledCount;
            if (syncPrefs != null &&
                pullRes.maxServerTimestampMs != null &&
                _isRunning &&
                _syncGeneration == syncGen &&
                ref.read(firebaseAuthProvider).currentUser?.uid == syncUid) {
              await syncPrefs.advanceLastSyncTime(
                syncUid,
                processor.collectionName,
                pullRes.maxServerTimestampMs,
              );
            }
          }

          int pushed = 0;
          if (_isRunning &&
              _syncGeneration == syncGen &&
              ref.read(firebaseAuthProvider).currentUser?.uid == syncUid) {
            final pushRes = await processor.pushPendingChanges();
            pushed = pushRes.pushedCount;
            totalFailedItems += pushRes.failedCount;
            if (pushRes.lastError != null) {
              lastError = pushRes.lastError;
            }
          }

          transferred += pushed + pulled;
        } catch (e, st) {
          hadTransientError = true;
          lastError = e;
          AppLogger.e(
            "CloudSyncService: Error syncing processor '${processor.entityName}' (cursor unchanged)",
            error: e,
            stack: st,
          );
        }
      }

      if (!_isRunning ||
          _syncGeneration != syncGen ||
          ref.read(firebaseAuthProvider).currentUser?.uid != syncUid) {
        return;
      }

      final pendingCount = await computePendingCount();
      if (hadTransientError) {
        statusNotifier.markSyncFailure(
          error: lastError?.toString() ?? 'Sync failed',
          pendingCount: pendingCount,
        );
        _scheduleRetry(syncGen, syncUid);
      } else {
        _retryAttempt = 0;
        if (shouldPull) {
          _hasCompletedInitialPull = true;
        }
        final syncedAt = DateTime.now();
        if (syncPrefs != null) {
          await syncPrefs.setLastSuccessfulSyncMs(syncUid, syncedAt.millisecondsSinceEpoch);
          if (shouldPull) {
            unawaited(_maybeCompactTombstones(syncPrefs, syncUid));
          }
        }
        statusNotifier.markSyncSuccess(
          syncedAt: syncedAt,
          pendingCount: pendingCount,
          failedItemCount: totalFailedItems,
          partialError: lastError?.toString(),
        );
        AppLogger.d(
          "CloudSyncService: Sync pipeline completed (transferred: $transferred, pending: $pendingCount, failed: $totalFailedItems).",
        );
      }
    } catch (e, st) {
      AppLogger.e("CloudSyncService: Unexpected error during sync pipeline execution", error: e, stack: st);
      final pendingCount = await computePendingCount();
      statusNotifier.markSyncFailure(error: e.toString(), pendingCount: pendingCount);
      _scheduleRetry(syncGen, syncUid);
    } finally {
      _isSyncing = false;
      if (_pendingResync && _isRunning) {
        final nextPull = _pendingPullRemote;
        final nextForceFull = _pendingForceFullPull;
        _pendingResync = false;
        _pendingPullRemote = false;
        _pendingForceFullPull = false;
        unawaited(
          executeFullSync(
            pullRemote: nextPull,
            forceFullPull: nextForceFull,
          ),
        );
      } else {
        _pendingResync = false;
        _pendingPullRemote = false;
        _pendingForceFullPull = false;
      }
    }
  }
}
