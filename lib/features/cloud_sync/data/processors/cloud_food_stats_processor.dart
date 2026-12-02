import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import '../../../../database/drift/daily_food_stats/daily_food_stats_dao.dart';
import '../../../../database/services/firebase/firestore_food_stats_history_service.dart';
import 'cloud_entity_processor.dart';

final cloudFoodStatsProcessorProvider = Provider<CloudFoodStatsProcessor>((ref) {
  return CloudFoodStatsProcessor(ref);
});

class CloudFoodStatsProcessor extends CloudEntityProcessor {
  CloudFoodStatsProcessor(super.ref);

  @override
  String get entityName => 'food_stats';

  @override
  String get collectionName => 'data';

  @override
  int get dependencyLevel => 3;

  @override
  Future<int> pushPendingChanges() async {
    try {
      final dao = ref.read(dailyFoodStatsDaoProvider);
      final service = FirestoreFoodStatsHistoryService.instance;
      final pendingList = await dao.getPendingCloudStats();

      if (pendingList.isEmpty) return 0;

      for (final item in pendingList) {
        if (item.deletedAt != null) {
          await service.deleteFoodStatsFromCloud(item.dayId, item.dateYear);
        } else {
          await service.pushDayStatsToCloud(
            dayId: item.dayId,
            dateYear: item.dateYear,
            totalCalories: item.totalCalories,
          );
        }
      }

      await dao.markAsCloudSynced(pendingList.map((f) => f.dayId));
      AppLogger.d("CloudFoodStatsProcessor: Pushed ${pendingList.length} daily stats summaries to cloud.");
      return pendingList.length;
    } catch (e, st) {
      AppLogger.e("CloudFoodStatsProcessor: Failed to push pending daily stats", error: e, stack: st);
      return 0;
    }
  }

  @override
  Future<int> pullRemoteChanges(int lastSyncTime) async {
    return 0;
  }

  @override
  Future<void> processIncomingCloudItem(Map<String, dynamic> data) async {}
}
