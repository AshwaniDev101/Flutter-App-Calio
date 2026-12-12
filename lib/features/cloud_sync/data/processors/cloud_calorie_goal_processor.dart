import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/calorie_config.dart';
import '../../../../core/utils/logger.dart';
import '../../../../database/drift/calorie_goal_history/calorie_goal_history_dao.dart';
import '../../../../database/services/firebase/constants.dart';
import '../../../../database/services/firebase/firestore_calorie_goal_history_service.dart';
import '../../../../database/shared_preference/calorie_preferences.dart';
import 'cloud_entity_processor.dart';

final cloudCalorieGoalProcessorProvider =
    Provider<CloudCalorieGoalProcessor>((ref) {
  return CloudCalorieGoalProcessor(ref);
});

class CloudCalorieGoalProcessor extends CloudEntityProcessor {
  CloudCalorieGoalProcessor(super.ref);

  @override
  String get entityName => 'calorie_goal_history';

  @override
  String get collectionName => FirestoreConstants.colCalorieGoalHistory;

  @override
  int get dependencyLevel => 1;

  @override
  Future<int> pushPendingChanges() async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return 0;
    try {
      final dao = ref.read(calorieGoalHistoryDaoProvider);
      final service = FirestoreCalorieGoalHistoryService.instance;
      final prefs = ref.read(sharedPreferencesProvider);
      final calPrefs = prefs != null ? CaloriePreferences(prefs) : null;

      int syncedCount = 0;

      final pendingReplaceAll = calPrefs?.pendingReplaceAllGoalHistory ?? false;
      if (pendingReplaceAll) {
        final localRules = await dao.getAllRules();
        final keepDates = localRules.map((r) => r.effectiveDate).toSet();
        if (FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;
        await service.deleteRemoteRulesNotIn(keepDates);
        syncedCount += 1;
      }

      final pendingList = await dao.getPendingCloudRules();
      if (pendingList.isNotEmpty) {
        for (final entry in pendingList) {
          if (FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;
          await service.pushGoalRuleToCloud(entry);
        }

        if (FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;
        await dao.markAsCloudSynced(pendingList.map((e) => e.effectiveDate));
        AppLogger.d(
          "CloudCalorieGoalProcessor: Pushed ${pendingList.length} calorie goal rule(s) to cloud.",
        );
        syncedCount += pendingList.length;
      }

      if (pendingReplaceAll && calPrefs != null) {
        if (FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;
        await calPrefs.setPendingReplaceAllGoalHistory(false);
      }

      return syncedCount;
    } catch (e, st) {
      AppLogger.e(
        "CloudCalorieGoalProcessor: Failed to push pending calorie goal rules",
        error: e,
        stack: st,
      );
      return 0;
    }
  }

  @override
  Future<int> pullRemoteChanges(int lastSyncTime) async {
    final syncUid = FirebaseAuth.instance.currentUser?.uid;
    if (syncUid == null) return 0;
    try {
      final dao = ref.read(calorieGoalHistoryDaoProvider);
      final service = FirestoreCalorieGoalHistoryService.instance;
      final docs = await service.getRemoteGoalRules();
      if (docs.isEmpty || FirebaseAuth.instance.currentUser?.uid != syncUid) return 0;

      bool anyChanged = false;
      final Set<String> remoteDates = {};

      for (final doc in docs) {
        if (FirebaseAuth.instance.currentUser?.uid != syncUid) break;
        remoteDates.add(doc.id);
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        final changed = await dao.upsertRuleFromCloud(data);
        if (changed) anyChanged = true;
      }

      if (FirebaseAuth.instance.currentUser?.uid == syncUid) {
        final pruned = await dao.pruneSyncedRulesNotIn(remoteDates);
        if (pruned) anyChanged = true;
      }

      if (anyChanged) {
        await ref.read(calorieGoalTimelineProvider.notifier).reloadFromDatabase();
      }

      AppLogger.d(
        "CloudCalorieGoalProcessor: Pulled ${docs.length} calorie goal rule(s) from cloud (changed: $anyChanged).",
      );
      return docs.length;
    } catch (e, st) {
      AppLogger.e(
        "CloudCalorieGoalProcessor: Failed to pull remote calorie goal rules",
        error: e,
        stack: st,
      );
      return 0;
    }
  }

  @override
  Future<void> processIncomingCloudItem(Map<String, dynamic> data) async {
    try {
      final dao = ref.read(calorieGoalHistoryDaoProvider);
      final changed = await dao.upsertRuleFromCloud(data);
      if (changed) {
        await ref.read(calorieGoalTimelineProvider.notifier).reloadFromDatabase();
      }
    } catch (e, st) {
      AppLogger.e(
        "CloudCalorieGoalProcessor: Error processing incoming calorie goal rule",
        error: e,
        stack: st,
      );
    }
  }
}
