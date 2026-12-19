import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/helpers/timestamp_helper.dart';
import '../../../../core/utils/logger.dart';
import '../../../../database/drift/consumed_food_history/consumed_food_history_dao.dart';
import '../../../../database/services/firebase/constants.dart';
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
  String get collectionName => FirestoreConstants.colConsumedList;

  @override
  int get dependencyLevel => 2;

  @override
  Future<PushResult> pushPendingChanges() async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return (pushedCount: 0, failedCount: 0, lastError: null);

    final dao = ref.read(consumedFoodHistoryDaoProvider);
    final service = FirestoreConsumedDietFoodService.instance;
    final pendingList = await dao.getPendingCloudConsumedFoods();

    if (pendingList.isEmpty) return (pushedCount: 0, failedCount: 0, lastError: null);

    final expectedVersions = <String, int>{
      for (final item in pendingList) item.uuid: item.version,
    };

    final activePending = pendingList.where((f) => !f.isHardDeleted).toList();
    final tombstonePending = pendingList
        .where((f) => f.isHardDeleted)
        .map((f) => {
              'uuid': f.uuid,
              'consumedAt': f.consumedAt,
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
      final res = await service.pushConsumedFoodsBatch(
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
      "CloudConsumedFoodProcessor: Pushed ${succeededUuids.length}/${pendingList.length} consumed items ($failedCount failed).",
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
    final service = FirestoreConsumedDietFoodService.instance;
    final docs = await service.getRemoteConsumedFoods(sinceEpochMs: lastSyncTime);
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
      "CloudConsumedFoodProcessor: Pulled ${docs.length} consumed items from cloud (since: $lastSyncTime, maxServerMs: $maxServerMs).",
    );
    return (pulledCount: docs.length, maxServerTimestampMs: maxServerMs);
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
