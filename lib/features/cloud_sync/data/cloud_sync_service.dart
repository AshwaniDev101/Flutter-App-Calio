import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/calorie_config.dart';
import '../../../../core/utils/logger.dart';
import '../../../../database/firebase/auth/firebase_provider.dart';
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
  return CloudSyncService(ref);
});

class CloudSyncService {
  final Ref ref;
  bool _isRunning = false;
  bool _isSyncing = false;
  bool _pendingResync = false;
  bool _pendingPullRemote = false;
  int _syncGeneration = 0;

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

  void start() {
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
    final sessionStartTime = DateTime.now().subtract(const Duration(seconds: 10)).millisecondsSinceEpoch;
    AppLogger.d("CloudSyncService: Starting CloudSync engine for user: ${currentUser.uid}...");

    _subscribeToRemoteChanges(sessionStartTime);
    executeFullSync(pullRemote: true);
  }

  void stop() {
    _syncGeneration++;
    _cancelSubscriptions();
    _pendingResync = false;
    _pendingPullRemote = false;
    if (!_isRunning) return;
    _isRunning = false;
    AppLogger.d("CloudSyncService: Stopping CloudSync engine...");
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

  void _subscribeToRemoteChanges(int sessionStartTime) {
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

    final userSettingsService = FirestoreUserSettingsService.instance;
    final depositoryService = FirestoreDepositoryDietFoodService.instance;
    final consumedService = FirestoreConsumedDietFoodService.instance;
    final calorieGoalService = FirestoreCalorieGoalHistoryService.instance;

    _depositoryFoodSubscription = depositoryService.watchRemoteChanges(sessionStartTime).listen(
      (docSnapshots) async {
        if (docSnapshots.isEmpty || isSubStale()) return;
        AppLogger.d("CloudSyncService: Realtime update received for depository foods (${docSnapshots.length} items)");
        for (final doc in docSnapshots) {
          if (isSubStale()) break;
          final data = doc.data();
          if (data != null) {
            data['id'] = doc.id;
            await depositoryProcessor.processIncomingCloudItem(data);
          }
        }
      },
      onError: (e, st) {
        AppLogger.e("CloudSyncService: Error in depository food realtime stream", error: e, stack: st);
      },
    );

    _consumedFoodSubscription = consumedService.watchRemoteChanges(sessionStartTime).listen(
      (docSnapshots) async {
        if (docSnapshots.isEmpty || isSubStale()) return;
        AppLogger.d("CloudSyncService: Realtime update received for consumed foods (${docSnapshots.length} items)");
        for (final doc in docSnapshots) {
          if (isSubStale()) break;
          final data = doc.data();
          if (data != null) {
            data['id'] = doc.id;
            await consumedProcessor.processIncomingCloudItem(data);
          }
        }
      },
      onError: (e, st) {
        AppLogger.e("CloudSyncService: Error in consumed food realtime stream", error: e, stack: st);
      },
    );

    _calorieGoalSubscription = calorieGoalService.watchRemoteChanges(sessionStartTime).listen(
      (items) async {
        if (items.isEmpty || isSubStale()) return;
        AppLogger.d("CloudSyncService: Realtime update received for calorie goal rules (${items.length} items)");
        for (final item in items) {
          if (isSubStale()) break;
          await calorieGoalProcessor.processIncomingCloudItem(item);
        }
      },
      onError: (e, st) {
        AppLogger.e("CloudSyncService: Error in calorie goal history realtime stream", error: e, stack: st);
      },
    );

    _userSettingsSubscription = userSettingsService.watchRemoteChanges(sessionStartTime).listen(
      (data) async {
        if (isSubStale()) return;
        AppLogger.d("CloudSyncService: Realtime update received for user settings");
        await userSettingsProcessor.processIncomingCloudItem(data);
      },
      onError: (e, st) {
        AppLogger.e("CloudSyncService: Error in user settings realtime stream", error: e, stack: st);
      },
    );
  }

  bool _pendingForceFullPull = false;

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
    final syncUid = currentUser.uid;
    final syncGen = _syncGeneration;
    final syncStartMs = DateTime.now().millisecondsSinceEpoch;
    final prefs = ref.read(sharedPreferencesProvider);
    final syncPrefs = prefs != null ? SyncPreferences(prefs) : null;
    AppLogger.d(
      "CloudSyncService: Executing sync pipeline (pullRemote: $pullRemote, forceFullPull: $forceFullPull)...",
    );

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
          final pushed = await processor.pushPendingChanges();
          int pulled = 0;
          if (pullRemote &&
              _isRunning &&
              _syncGeneration == syncGen &&
              ref.read(firebaseAuthProvider).currentUser?.uid == syncUid) {
            final lastSyncTime = forceFullPull
                ? 0
                : (syncPrefs?.getLastSyncTime(syncUid, processor.collectionName) ?? 0);
            pulled = await processor.pullRemoteChanges(lastSyncTime);
            if (syncPrefs != null &&
                _isRunning &&
                _syncGeneration == syncGen &&
                ref.read(firebaseAuthProvider).currentUser?.uid == syncUid) {
              await syncPrefs.setLastSyncTime(
                syncUid,
                processor.collectionName,
                SyncPreferences.computeWatermark(syncStartMs),
              );
            }
          }
          transferred += pushed + pulled;
        } catch (e, st) {
          AppLogger.e(
            "CloudSyncService: Error syncing processor '${processor.entityName}' (cursor unchanged)",
            error: e,
            stack: st,
          );
        }
      }
      AppLogger.d("CloudSyncService: Sync pipeline completed (transferred: $transferred items).");
    } catch (e, st) {
      AppLogger.e("CloudSyncService: Error during sync pipeline execution", error: e, stack: st);
    } finally {
      _isSyncing = false;
      if (_pendingResync && _isRunning) {
        final shouldPull = _pendingPullRemote;
        final shouldForceFull = _pendingForceFullPull;
        _pendingResync = false;
        _pendingPullRemote = false;
        _pendingForceFullPull = false;
        unawaited(
          executeFullSync(
            pullRemote: shouldPull,
            forceFullPull: shouldForceFull,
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
