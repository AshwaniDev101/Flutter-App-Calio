import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import '../../../../database/firebase/auth/firebase_provider.dart';
import '../../../../database/services/firebase/firestore_consumed_diet_food_service.dart';
import '../../../../database/services/firebase/firestore_global_diet_food_service.dart';
import 'processors/cloud_consumed_food_processor.dart';
import 'processors/cloud_entity_processor.dart';
import 'processors/cloud_global_food_processor.dart';

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return CloudSyncService(ref);
});

class CloudSyncService {
  final Ref ref;
  bool _isRunning = false;
  bool _isSyncing = false;

  StreamSubscription<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _globalFoodSubscription;
  StreamSubscription<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _consumedFoodSubscription;

  bool get isRunning => _isRunning;

  List<CloudEntityProcessor> get _processors => [
        ref.read(cloudGlobalFoodProcessorProvider),
        ref.read(cloudConsumedFoodProcessorProvider),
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
    _isRunning = true;
    AppLogger.d("CloudSyncService: Starting CloudSync engine for user: ${currentUser.uid}...");

    _subscribeToRemoteChanges();
    executeFullSync();
  }

  void stop() {
    _cancelSubscriptions();
    if (!_isRunning) return;
    _isRunning = false;
    AppLogger.d("CloudSyncService: Stopping CloudSync engine...");
  }

  void _cancelSubscriptions() {
    _globalFoodSubscription?.cancel();
    _globalFoodSubscription = null;
    _consumedFoodSubscription?.cancel();
    _consumedFoodSubscription = null;
  }

  void _subscribeToRemoteChanges() {
    _cancelSubscriptions();
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    if (currentUser == null) return;

    final globalProcessor = ref.read(cloudGlobalFoodProcessorProvider);
    final consumedProcessor = ref.read(cloudConsumedFoodProcessorProvider);

    final globalService = FirestoreGlobalDietFoodService.instance;
    globalService.getRemoteGlobalFoods().then((docs) {
      for (final doc in docs) {
        final data = doc.data();
        data['id'] = doc.id;
        globalProcessor.processIncomingCloudItem(data);
      }
    }).catchError((e) {
      AppLogger.e("CloudSyncService: Error loading remote global foods", error: e);
    });

    final consumedService = FirestoreConsumedDietFoodService.instance;
    consumedService.getRemoteConsumedFoods().then((docs) {
      for (final doc in docs) {
        final data = doc.data();
        data['id'] = doc.id;
        consumedProcessor.processIncomingCloudItem(data);
      }
    }).catchError((e) {
      AppLogger.e("CloudSyncService: Error loading remote consumed foods", error: e);
    });
  }

  Future<void> executeFullSync() async {
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    if (currentUser == null) {
      AppLogger.d("CloudSyncService: No authenticated user. Sync skipped.");
      return;
    }
    if (!_isRunning || _isSyncing) return;
    _isSyncing = true;
    AppLogger.d("CloudSyncService: Executing full push/pull sync pipeline...");

    try {
      int transferred = 0;
      for (final processor in _processors) {
        final pushed = await processor.pushPendingChanges();
        final pulled = await processor.pullRemoteChanges(0);
        transferred += pushed + pulled;
      }
      AppLogger.d("CloudSyncService: Sync pipeline completed successfully (transferred: $transferred items).");
    } catch (e, st) {
      AppLogger.e("CloudSyncService: Error during sync pipeline execution", error: e, stack: st);
    } finally {
      _isSyncing = false;
    }
  }
}
