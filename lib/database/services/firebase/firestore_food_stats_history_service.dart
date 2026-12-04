import 'package:calio/core/helpers/date_time_helper.dart';
import 'package:calio/core/helpers/timestamp_helper.dart';
import 'package:calio/database/services/firebase/constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/utils/logger.dart';
import '../../../features/home/models/food_stats.dart';
import '../../drift/local_database.dart';

class FirestoreFoodStatsHistoryService {
  FirestoreFoodStatsHistoryService._();

  static final instance = FirestoreFoodStatsHistoryService._();

  FirebaseFirestore? get _db {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  final String _userId = 'user1';

  CollectionReference<Map<String, dynamic>>? get _dailyStatsCollection {
    final db = _db;
    if (db == null) return null;
    return db
        .collection(FirestoreConstants.colUsers)
        .doc(_userId)
        .collection('daily_stats');
  }

  DocumentReference<Map<String, dynamic>>? _dayDocument(DateTime date) {
    return _dailyStatsCollection?.doc(DateTimeHelper.toIsoDateString(date));
  }

  Stream<FoodStats?> watchCurrentDayDashboardFoodStats(DateTime dateTime) {
    final docRef = _dayDocument(dateTime);
    if (docRef == null) return Stream.value(null);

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
    final col = _dailyStatsCollection;
    if (col == null) return Stream.value([]);
    final ref = col
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: yearPrefix)
        .where(FieldPath.documentId, isLessThan: '${year + 1}-');

    return ref.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? 0.0;
        final createdTs = TimestampHelper.parseToDateTime(data['createdAt']) ?? DateTime.now();
        final updatedTs = TimestampHelper.parseToDateTime(data['lastUpdatedAt']) ?? DateTime.now();

        return DailyFoodStat(
          date: doc.id,
          totalCalories: calories,
          version: data['version'] ?? 0,
          createdAt: createdTs,
          lastUpdatedAt: updatedTs,
          deletedAt: null,
          cloudSyncStatus: 0,
        );
      }).toList();
    });
  }

  Future<List<DailyFoodStat>> getAllFoodStats({required int year}) async {
    final yearPrefix = '$year-';
    final col = _dailyStatsCollection;
    if (col == null) return [];
    final ref = col
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: yearPrefix)
        .where(FieldPath.documentId, isLessThan: '${year + 1}-');

    final snapshot = await ref.get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? 0.0;
      final createdTs = TimestampHelper.parseToDateTime(data['createdAt']) ?? DateTime.now();
      final updatedTs = TimestampHelper.parseToDateTime(data['lastUpdatedAt']) ?? DateTime.now();

      return DailyFoodStat(
        date: doc.id,
        totalCalories: calories,
        version: data['version'] ?? 0,
        createdAt: createdTs,
        lastUpdatedAt: updatedTs,
        deletedAt: null,
        cloudSyncStatus: 0,
      );
    }).toList();
  }

  Future<void> pushDayStatsToCloud({
    required String dateKey,
    required double totalCalories,
  }) async {
    final col = _dailyStatsCollection;
    if (col == null) return;
    final docRef = col.doc(dateKey);
    await docRef.set({
      FirestoreConstants.fieldFoodStats: {'calories': totalCalories, 'version': 1},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteFoodStatsFromCloud(String dateKey) async {
    final col = _dailyStatsCollection;
    if (col == null) return;
    final docRef = col.doc(dateKey);
    final consumedColRef = docRef.collection(FirestoreConstants.colConsumedList);
    await _deleteSubcollectionInBatches(consumedColRef);
    await docRef.delete();
  }

  Future<void> deleteFoodStats({required DateTime cardDateTime}) async {
    final dayDocRef = _dayDocument(cardDateTime);
    if (dayDocRef == null) return;
    final consumedColRef = dayDocRef.collection(FirestoreConstants.colConsumedList);

    AppLogger.d("FirestoreFoodStatsHistoryService: Permanently deleting day stats and consumed subcollection for ${DateTimeHelper.toIsoDateString(cardDateTime)}");

    await _deleteSubcollectionInBatches(consumedColRef);
    await dayDocRef.delete();
  }

  Future<void> _deleteSubcollectionInBatches(CollectionReference collection) async {
    final db = _db;
    if (db == null) return;
    const int batchSize = 20;
    var snapshot = await collection.limit(batchSize).get();

    while (snapshot.docs.isNotEmpty) {
      final batch = db.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      snapshot = await collection.limit(batchSize).get();
    }
  }
}
