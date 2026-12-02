import 'package:calio/core/helpers/date_time_helper.dart';
import 'package:calio/database/services/firebase/constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/logger.dart';
import '../../../features/home/models/food_stats.dart';
import '../../drift/local_database.dart';

class FirestoreFoodStatsHistoryService {
  FirestoreFoodStatsHistoryService._();

  static final instance = FirestoreFoodStatsHistoryService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final String _userId = 'user1';

  CollectionReference<Map<String, dynamic>> get _dailyStatsCollection {
    return _db
        .collection(FirestoreConstants.colUsers)
        .doc(_userId)
        .collection('daily_stats');
  }

  DocumentReference<Map<String, dynamic>> _dayDocument(DateTime date) {
    final dateKey = DateTimeHelper.toIsoDateString(date);
    return _dailyStatsCollection.doc(dateKey);
  }

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime dateTime) {
    final docRef = _dayDocument(dateTime);

    return docRef.snapshots().map((snapshot) {
      if (!snapshot.exists) return null;

      final data = snapshot.data();
      if (data == null || data[FirestoreConstants.fieldFoodStats] == null) {
        return null;
      }

      return FoodStats.fromMap(
        Map<String, dynamic>.from(data[FirestoreConstants.fieldFoodStats]),
      );
    });
  }

  Stream<List<DailyFoodStat>> watchYearStats({required int year}) {
    final yearPrefix = '$year-';
    final ref = _dailyStatsCollection
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: yearPrefix)
        .where(FieldPath.documentId, isLessThan: '${year + 1}-');

    return ref.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? 0.0;
        final rawCreated = data['createdAt'];
        final createdTs = (rawCreated is Timestamp) ? rawCreated : Timestamp.now();
        final rawUpdated = data['lastUpdatedAt'];
        final updatedTs = (rawUpdated is Timestamp) ? rawUpdated : Timestamp.now();

        return DailyFoodStat(
          date: doc.id,
          totalCalories: calories,
          version: data['version'] ?? 0,
          createdAt: createdTs.toDate(),
          lastUpdatedAt: updatedTs.toDate(),
          deletedAt: null,
          cloudSyncStatus: 0,
        );
      }).toList();
    });
  }

  Future<List<DailyFoodStat>> getAllFoodStats({required int year}) async {
    final yearPrefix = '$year-';
    final ref = _dailyStatsCollection
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: yearPrefix)
        .where(FieldPath.documentId, isLessThan: '${year + 1}-');

    final snapshot = await ref.get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? 0.0;
      final rawCreated = data['createdAt'];
      final createdTs = (rawCreated is Timestamp) ? rawCreated : Timestamp.now();
      final rawUpdated = data['lastUpdatedAt'];
      final updatedTs = (rawUpdated is Timestamp) ? rawUpdated : Timestamp.now();

      return DailyFoodStat(
        date: doc.id,
        totalCalories: calories,
        version: data['version'] ?? 0,
        createdAt: createdTs.toDate(),
        lastUpdatedAt: updatedTs.toDate(),
        deletedAt: null,
        cloudSyncStatus: 0,
      );
    }).toList();
  }

  Future<void> pushDayStatsToCloud({
    required String dateKey,
    required double totalCalories,
  }) async {
    final docRef = _dailyStatsCollection.doc(dateKey);
    await docRef.set({
      FirestoreConstants.fieldFoodStats: {'calories': totalCalories, 'version': 1},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteFoodStatsFromCloud(String dateKey) async {
    final docRef = _dailyStatsCollection.doc(dateKey);
    final consumedColRef = docRef.collection(FirestoreConstants.colConsumedList);
    await _deleteSubcollectionInBatches(consumedColRef);
    await docRef.delete();
  }

  Future<void> deleteFoodStats({required DateTime cardDateTime}) async {
    final dayDocRef = _dayDocument(cardDateTime);
    final consumedColRef = dayDocRef.collection(FirestoreConstants.colConsumedList);

    AppLogger.d("FirestoreFoodStatsHistoryService: Permanently deleting day stats and consumed subcollection for ${DateTimeHelper.toIsoDateString(cardDateTime)}");

    await _deleteSubcollectionInBatches(consumedColRef);
    await dayDocRef.delete();
  }

  Future<void> _deleteSubcollectionInBatches(CollectionReference collection) async {
    const int batchSize = 20;
    var snapshot = await collection.limit(batchSize).get();

    while (snapshot.docs.isNotEmpty) {
      final batch = _db.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      snapshot = await collection.limit(batchSize).get();
    }
  }
}
