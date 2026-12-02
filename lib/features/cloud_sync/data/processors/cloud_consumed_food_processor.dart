import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import '../../../../database/drift/consumed_diet_foods/consumed_diet_foods_dao.dart';
import '../../../../database/services/firebase/firestore_consumed_diet_food_service.dart';
import 'cloud_entity_processor.dart';

final cloudConsumedFoodProcessorProvider = Provider<CloudConsumedFoodProcessor>((ref) {
  return CloudConsumedFoodProcessor(ref);
});

class CloudConsumedFoodProcessor extends CloudEntityProcessor {
  CloudConsumedFoodProcessor(super.ref);

  @override
  String get entityName => 'consumed_food';

  @override
  String get collectionName => 'food_consumed_list';

  @override
  int get dependencyLevel => 2;

  @override
  Future<int> pushPendingChanges() async {
    try {
      final dao = ref.read(consumedDietFoodsDaoProvider);
      final service = FirestoreConsumedDietFoodService.instance;
      final pendingList = await dao.getPendingCloudConsumedFoods();

      if (pendingList.isEmpty) return 0;

      for (final item in pendingList) {
        if (item.deletedAt != null || item.isHardDeleted) {
          await service.deleteConsumedFoodFromCloud(item.uuid, item.dayId, item.dateYear);
        } else {
          await service.pushConsumedFoodToCloud(
            uuid: item.uuid,
            dayId: item.dayId,
            dateYear: item.dateYear,
            count: item.count,
            calories: item.calories,
          );
        }
      }

      await dao.markAsCloudSynced(pendingList.map((f) => f.uuid));
      AppLogger.d("CloudConsumedFoodProcessor: Pushed ${pendingList.length} consumed items to cloud.");
      return pendingList.length;
    } catch (e, st) {
      AppLogger.e("CloudConsumedFoodProcessor: Failed to push pending consumed items", error: e, stack: st);
      return 0;
    }
  }

  @override
  Future<int> pullRemoteChanges(int lastSyncTime) async {
    try {
      final service = FirestoreConsumedDietFoodService.instance;
      final docs = await service.getRemoteConsumedFoods();
      if (docs.isEmpty) return 0;

      for (final doc in docs) {
        final data = doc.data();
        data['id'] = doc.id;
        final dayId = doc.reference.parent.parent?.id ?? '';
        final dateYearStr = doc.reference.parent.parent?.parent.parent?.id ?? '${DateTime.now().year}';
        final dateYear = int.tryParse(dateYearStr) ?? DateTime.now().year;

        await processIncomingCloudItemWithContext(data, dayId, dateYear);
      }

      AppLogger.d("CloudConsumedFoodProcessor: Pulled ${docs.length} consumed items from cloud.");
      return docs.length;
    } catch (e, st) {
      AppLogger.e("CloudConsumedFoodProcessor: Failed to pull remote consumed items", error: e, stack: st);
      return 0;
    }
  }

  @override
  Future<void> processIncomingCloudItem(Map<String, dynamic> data) async {
    final dayId = data['dayId'] as String? ?? '1-1';
    final dateYear = data['dateYear'] as int? ?? DateTime.now().year;
    await processIncomingCloudItemWithContext(data, dayId, dateYear);
  }

  Future<void> processIncomingCloudItemWithContext(Map<String, dynamic> data, String dayId, int dateYear) async {
    try {
      final dao = ref.read(consumedDietFoodsDaoProvider);
      await dao.upsertConsumedFoodFromCloud(data, dayId, dateYear);
    } catch (e, st) {
      AppLogger.e("CloudConsumedFoodProcessor: Error processing incoming consumed item", error: e, stack: st);
    }
  }
}
