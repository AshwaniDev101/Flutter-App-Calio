import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/helpers/timestamp_helper.dart';
import '../../../../core/utils/logger.dart';
import '../../../../database/drift/depository_foods/depository_foods_dao.dart';
import '../../../../database/services/firebase/constants.dart';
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
  String get collectionName => FirestoreConstants.colGlobalFoodList;

  @override
  int get dependencyLevel => 1;

  @override
  Future<PushResult> pushPendingChanges() async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return (pushedCount: 0, failedCount: 0, lastError: null);

    final dao = ref.read(depositoryFoodsDaoProvider);
    final service = FirestoreDepositoryDietFoodService.instance;
    final pendingList = await dao.getPendingCloudFoods();

    if (pendingList.isEmpty) return (pushedCount: 0, failedCount: 0, lastError: null);

    final expectedVersions = <String, int>{
      for (final food in pendingList) food.uuid: food.version,
    };

    final activePending = pendingList.where((f) => !f.isHardDeleted).toList();
    final tombstonePending = pendingList
        .where((f) => f.isHardDeleted)
        .map((f) => {
              'uuid': f.uuid,
              'name': f.name,
              'deletedAt': f.deletedAt,
              'updatedAt': f.updatedAt,
              'version': f.version,
              'isHardDeleted': true,
            })
        .toList();

    bool isSameUser() => FirebaseAuth.instance.currentUser?.uid == syncUid;

    final succeededUuids = <String>[];
    int failedCount = 0;
    Object? lastError;

    if (activePending.isNotEmpty) {
      if (!isSameUser()) return (pushedCount: 0, failedCount: 0, lastError: null);
      final res = await service.pushDepositoryFoodsBatch(
        activePending,
        shouldContinue: isSameUser,
      );
      succeededUuids.addAll(res.succeededUuids);
      failedCount += res.failedUuids.length;
      lastError = res.lastError ?? lastError;
    }

    if (tombstonePending.isNotEmpty) {
      if (!isSameUser()) return (pushedCount: succeededUuids.length, failedCount: failedCount, lastError: lastError);
      final res = await service.pushTombstones(
        tombstonePending,
        shouldContinue: isSameUser,
      );
      succeededUuids.addAll(res.succeededUuids);
      failedCount += res.failedUuids.length;
      lastError = res.lastError ?? lastError;
    }

    if (succeededUuids.isNotEmpty && isSameUser()) {
      await dao.markAsCloudSynced(
        succeededUuids,
        expectedVersions: expectedVersions,
      );
    }

    AppLogger.d(
      "CloudDepositoryFoodProcessor: Pushed ${succeededUuids.length}/${pendingList.length} depository foods ($failedCount failed).",
    );
    return (
      pushedCount: succeededUuids.length,
      failedCount: failedCount,
      lastError: lastError,
    );
  }

  @override
  Future<PullResult> pullRemoteChanges(int lastSyncTime) async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return (pulledCount: 0, maxServerTimestampMs: null);
    final service = FirestoreDepositoryDietFoodService.instance;
    final docs = await service.getRemoteDepositoryFoods(sinceEpochMs: lastSyncTime);
    if (docs.isEmpty || FirebaseAuth.instance.currentUser?.uid != syncUid) {
      return (pulledCount: 0, maxServerTimestampMs: null);
    }

    int? maxServerMs;
    for (final doc in docs) {
      if (FirebaseAuth.instance.currentUser?.uid != syncUid) break;
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      final serverDt = TimestampHelper.parseToDateTime(data[FirestoreConstants.fieldLastUpdatedAt]);
      if (serverDt != null) {
        final ms = serverDt.millisecondsSinceEpoch;
        maxServerMs = maxServerMs == null ? ms : math.max(maxServerMs, ms);
      }
      await processIncomingCloudItem(data);
    }

    AppLogger.d(
      "CloudDepositoryFoodProcessor: Pulled ${docs.length} depository foods from cloud (since: $lastSyncTime, maxServerMs: $maxServerMs).",
    );
    return (pulledCount: docs.length, maxServerTimestampMs: maxServerMs);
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
