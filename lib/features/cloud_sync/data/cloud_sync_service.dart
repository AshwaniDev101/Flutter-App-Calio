import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import 'processors/cloud_consumed_food_processor.dart';
import 'processors/cloud_entity_processor.dart';
import 'processors/cloud_food_stats_processor.dart';
import 'processors/cloud_global_food_processor.dart';

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return CloudSyncService(ref);
});

class CloudSyncService {
  final Ref ref;
  bool _isRunning = false;
  bool _isSyncing = false;

  bool get isRunning => _isRunning;

  List<CloudEntityProcessor> get _processors => [
        ref.read(cloudGlobalFoodProcessorProvider),
        ref.read(cloudConsumedFoodProcessorProvider),
        ref.read(cloudFoodStatsProcessorProvider),
      ];

  CloudSyncService(this.ref);

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    AppLogger.d("CloudSyncService: Starting CloudSync engine...");
    executeFullSync();
  }

  void stop() {
    _isRunning = false;
    AppLogger.d("CloudSyncService: Stopping CloudSync engine...");
  }

  Future<void> executeFullSync() async {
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
