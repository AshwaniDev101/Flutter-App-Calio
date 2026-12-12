import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/logger.dart';
import '../../../../database/drift/depository_foods/depository_foods_dao.dart';
import '../../../../database/services/firebase/firestore_depository_diet_food_service.dart';
import 'cloud_entity_processor.dart';

final cloudDepositoryFoodProcessorProvider = Provider<CloudDepositoryFoodProcessor>((ref) {
  return CloudDepositoryFoodProcessor(ref);
});

class CloudDepositoryFoodProcessor extends CloudEntityProcessor {
  CloudDepositoryFoodProcessor(super.ref);

  @override
  String get entityName => 'depository_food';

  @override
  String get collectionName => 'food_list';

  @override
  int get dependencyLevel => 1;

  @override
  Future<int> pushPendingChanges() async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return 0;
    try {
      final dao = ref.read(depositoryFoodsDaoProvider);
      final service = FirestoreDepositoryDietFoodService.instance;
      final pendingList = await dao.getPendingCloudFoods();

      if (pendingList.isEmpty) return 0;

      final expectedVersions = <String, int>{
        for (final food in pendingList) food.uuid: food.version,
      };

      final activePending = pendingList.where((f) => !f.isHardDeleted).toList();
      final tombstonePending = pendingList.where((f) => f.isHardDeleted).map((f) => {
        'uuid': f.uuid,
        'name': f.name,
        'deletedAt': f.deletedAt,
        'isHardDeleted': true,
      }).toList();

      for (final food in activePending) {
        if (FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;
        await service.addDepositoryFoodToCloud(
          food.uuid,
          food.name,
          food.calories,
          food.measurementValue,
          description: food.description,
          measurementType: food.measurementType,
          price: food.price,
          currency: food.currency,
          deletedAt: food.deletedAt,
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
      AppLogger.d("CloudDepositoryFoodProcessor: Pushed ${pendingList.length} depository foods to cloud.");
      return pendingList.length;
    } catch (e, st) {
      AppLogger.e("CloudDepositoryFoodProcessor: Failed to push pending depository foods", error: e, stack: st);
      return 0;
    }
  }

  @override
  Future<int> pullRemoteChanges(int lastSyncTime) async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return 0;
    try {
      final service = FirestoreDepositoryDietFoodService.instance;
      final docs = await service.getRemoteDepositoryFoods();
      if (docs.isEmpty || FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;

      for (final doc in docs) {
        if (FirebaseAuth.instance.currentUser?.uid != syncUid) break;
        final data = doc.data();
        data['id'] = doc.id;
        await processIncomingCloudItem(data);
      }

      AppLogger.d("CloudDepositoryFoodProcessor: Pulled ${docs.length} depository foods from cloud.");
      return docs.length;
    } catch (e, st) {
      AppLogger.e("CloudDepositoryFoodProcessor: Failed to pull remote depository foods", error: e, stack: st);
      return 0;
    }
  }

  @override
  Future<void> processIncomingCloudItem(Map<String, dynamic> data) async {
    try {
      final dao = ref.read(depositoryFoodsDaoProvider);
      await dao.upsertFoodFromCloud(data);
    } catch (e, st) {
      AppLogger.e("CloudDepositoryFoodProcessor: Error processing incoming depository food", error: e, stack: st);
    }
  }
}
