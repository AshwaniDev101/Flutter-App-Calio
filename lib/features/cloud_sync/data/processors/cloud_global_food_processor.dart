import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import '../../../../database/drift/global_foods/global_foods_dao.dart';
import '../../../../database/services/firebase/firestore_global_diet_food_service.dart';
import 'cloud_entity_processor.dart';

final cloudGlobalFoodProcessorProvider = Provider<CloudGlobalFoodProcessor>((ref) {
  return CloudGlobalFoodProcessor(ref);
});

class CloudGlobalFoodProcessor extends CloudEntityProcessor {
  CloudGlobalFoodProcessor(super.ref);

  @override
  String get entityName => 'global_food';

  @override
  String get collectionName => 'food_list';

  @override
  int get dependencyLevel => 1;

  @override
  Future<int> pushPendingChanges() async {
    if (FirebaseAuth.instance.currentUser == null) return 0;
    try {
      final dao = ref.read(globalFoodsDaoProvider);
      final service = FirestoreGlobalDietFoodService.instance;
      final pendingList = await dao.getPendingCloudFoods();

      if (pendingList.isEmpty) return 0;

      final activePending = pendingList.where((f) => !f.isHardDeleted).toList();
      final tombstonePending = pendingList.where((f) => f.isHardDeleted).map((f) => {
        'uuid': f.uuid,
        'name': f.name,
        'deletedAt': f.deletedAt,
        'isHardDeleted': true,
      }).toList();

      for (final food in activePending) {
        await service.addGlobalFoodToCloud(
          food.uuid,
          food.name,
          food.calories,
          food.weight,
          deletedAt: food.deletedAt,
          isHardDeleted: false,
        );
      }

      if (tombstonePending.isNotEmpty) {
        await service.pushTombstones(tombstonePending);
      }

      await dao.markAsCloudSynced(pendingList.map((f) => f.uuid));
      AppLogger.d("CloudGlobalFoodProcessor: Pushed ${pendingList.length} global foods to cloud.");
      return pendingList.length;
    } catch (e, st) {
      AppLogger.e("CloudGlobalFoodProcessor: Failed to push pending global foods", error: e, stack: st);
      return 0;
    }
  }

  @override
  Future<int> pullRemoteChanges(int lastSyncTime) async {
    if (FirebaseAuth.instance.currentUser == null) return 0;
    try {
      final service = FirestoreGlobalDietFoodService.instance;
      final docs = await service.getRemoteGlobalFoods();
      if (docs.isEmpty) return 0;

      for (final doc in docs) {
        final data = doc.data();
        data['id'] = doc.id;
        await processIncomingCloudItem(data);
      }

      AppLogger.d("CloudGlobalFoodProcessor: Pulled ${docs.length} global foods from cloud.");
      return docs.length;
    } catch (e, st) {
      AppLogger.e("CloudGlobalFoodProcessor: Failed to pull remote global foods", error: e, stack: st);
      return 0;
    }
  }

  @override
  Future<void> processIncomingCloudItem(Map<String, dynamic> data) async {
    try {
      final dao = ref.read(globalFoodsDaoProvider);
      await dao.upsertFoodFromCloud(data);
    } catch (e, st) {
      AppLogger.e("CloudGlobalFoodProcessor: Error processing incoming global food", error: e, stack: st);
    }
  }
}
