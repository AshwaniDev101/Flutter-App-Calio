import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import '../../../../database/drift/consumed_food_history/consumed_food_history_dao.dart';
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
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return 0;
    try {
      final dao = ref.read(consumedFoodHistoryDaoProvider);
      final service = FirestoreConsumedDietFoodService.instance;
      final pendingList = await dao.getPendingCloudConsumedFoods();

      if (pendingList.isEmpty) return 0;

      final expectedVersions = <String, int>{
        for (final item in pendingList) item.uuid: item.version,
      };

      final activePending = pendingList.where((f) => !f.isHardDeleted).toList();
      final tombstonePending = pendingList.where((f) => f.isHardDeleted).map((f) => {
        'uuid': f.uuid,
        'consumedAt': f.consumedAt,
        'isHardDeleted': true,
      }).toList();

      for (final item in activePending) {
        if (FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;
        await service.pushConsumedFoodToCloud(
          uuid: item.uuid,
          depositoryFoodId: item.depositoryFoodId,
          name: item.name,
          description: item.description,
          quantity: item.quantity,
          calories: item.calories,
          measurementValue: item.measurementValue,
          measurementType: item.measurementType,
          price: item.price,
          currency: item.currency,
          consumedAt: item.consumedAt,
          deletedAt: item.deletedAt,
          isHardDeleted: false,
        );
      }

      if (tombstonePending.isNotEmpty) {
        if (FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;
        await service.pushTombstones(tombstonePending);
      }

      if (FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;
      await dao.markAsCloudSynced(
        pendingList.map((f) => f.uuid),
        expectedVersions: expectedVersions,
      );
      AppLogger.d("CloudConsumedFoodProcessor: Pushed ${pendingList.length} consumed items to cloud.");
      return pendingList.length;
    } catch (e, st) {
      AppLogger.e("CloudConsumedFoodProcessor: Failed to push pending consumed items", error: e, stack: st);
      return 0;
    }
  }

  @override
  Future<int> pullRemoteChanges(int lastSyncTime) async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return 0;
    try {
      final service = FirestoreConsumedDietFoodService.instance;
      final docs = await service.getRemoteConsumedFoods();
      if (docs.isEmpty || FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;

      for (final doc in docs) {
        if (FirebaseAuth.instance.currentUser?.uid != syncUid) break;
        final data = doc.data();
        data['id'] = doc.id;
        await processIncomingCloudItem(data);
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
    try {
      final dao = ref.read(consumedFoodHistoryDaoProvider);
      await dao.upsertConsumedFoodFromCloud(data);
    } catch (e, st) {
      AppLogger.e("CloudConsumedFoodProcessor: Error processing incoming consumed item", error: e, stack: st);
    }
  }
}
