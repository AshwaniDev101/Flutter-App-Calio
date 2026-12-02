import 'package:calio/database/services/firebase/constants.dart';
import 'package:calio/core/helpers/date_time_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/logger.dart';
import '../../../../features/calorie_counter/models/food_stats.dart';
import '../../drift/local_database.dart';

class FirestoreConsumedDietFoodService {
  FirestoreConsumedDietFoodService._();

  static final instance = FirestoreConsumedDietFoodService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final String _userId = 'user1';

  DocumentReference<Map<String, dynamic>> _dayDocument(DateTime date) {
    final dayId = DateTimeHelper.toDayMonthId(date);
    return _db
        .collection(FirestoreConstants.colUsers)
        .doc(_userId)
        .collection(FirestoreConstants.colHistory)
        .doc('${date.year}')
        .collection(FirestoreConstants.colData)
        .doc(dayId);
  }

  DocumentReference<Map<String, dynamic>> _dayDocumentById(String dayId, int dateYear) {
    return _db
        .collection(FirestoreConstants.colUsers)
        .doc(_userId)
        .collection(FirestoreConstants.colHistory)
        .doc('$dateYear')
        .collection(FirestoreConstants.colData)
        .doc(dayId);
  }

  CollectionReference<Map<String, dynamic>> _consumedCollection(DateTime date) {
    return _dayDocument(date).collection(FirestoreConstants.colConsumedList);
  }

  Stream<List<ConsumedDietFood>> watchConsumedFood(DateTime dateTime) {
    return _consumedCollection(dateTime).snapshots().map((snapshot) {
      final List<ConsumedDietFood> list = [];

      for (final doc in snapshot.docs) {
        try {
          final data = Map<String, dynamic>.from(doc.data());
          final count = (data['count'] as num?)?.toDouble() ?? 1.0;
          final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? 0.0;
          final rawTs = data['timestamp'] ?? data['createdAt'] ?? data['lastUpdatedAt'];
          final ts = (rawTs is Timestamp) ? rawTs : Timestamp.now();

          list.add(
            ConsumedDietFood(
              uuid: doc.id,
              dayId: DateTimeHelper.toDayMonthId(dateTime),
              dateYear: dateTime.year,
              count: count,
              calories: calories,
              version: data['version'] ?? 0,
              createdAt: ts.toDate(),
              updatedAt: ts.toDate(),
              deletedAt: null,
              isHardDeleted: false,
              cloudSyncStatus: 0,
            ),
          );
        } catch (e, st) {
          AppLogger.e('FirestoreConsumedDietFoodService: ConsumedDietFood parse failed (id: ${doc.id})', error: e, stack: st);
        }
      }

      return list;
    });
  }

  Future<void> pushConsumedFoodToCloud({
    required String uuid,
    required String dayId,
    required int dateYear,
    required double count,
    required double calories,
  }) async {
    final dayRef = _dayDocumentById(dayId, dateYear);
    final colRef = dayRef.collection(FirestoreConstants.colConsumedList);

    await colRef.doc(uuid).set({
      'count': count,
      'foodStats': {'calories': calories},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteConsumedFoodFromCloud(String uuid, String dayId, int dateYear) async {
    final dayRef = _dayDocumentById(dayId, dateYear);
    await dayRef.collection(FirestoreConstants.colConsumedList).doc(uuid).delete();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteConsumedFoods() async {
    final now = DateTime.now();
    final col = _consumedCollection(now);
    final snapshot = await col.get();
    return snapshot.docs;
  }

  Future<void> updateConsumedFood(
    ConsumedDietFood newItem,
    ConsumedDietFood oldItem,
    DateTime dateTime,
  ) async {
    final dayDocRef = _dayDocument(dateTime);
    final foodDocRef = _consumedCollection(dateTime).doc(newItem.uuid);

    AppLogger.d("FirestoreConsumedDietFoodService: Updating consumed item (id: ${newItem.uuid})");

    await _db.runTransaction((transaction) async {
      final dailySnapshot = await transaction.get(dayDocRef);

      final currentStats = dailySnapshot.exists &&
              dailySnapshot.data()?['foodStats'] != null
          ? FoodStats.fromMap(dailySnapshot.data()!['foodStats'])
          : const FoodStats.empty();

      final deltaCalories = (newItem.calories * newItem.count) -
          (oldItem.calories * oldItem.count);

      final newTotalStats = FoodStats(calories: currentStats.calories + deltaCalories);

      transaction.set(foodDocRef, {
        'count': newItem.count,
        'foodStats': {'calories': newItem.calories},
      });

      transaction.set(
        dayDocRef,
        {
          if (!dailySnapshot.exists)
            FirestoreConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
          FirestoreConstants.fieldFoodStats: newTotalStats.toMap(),
          FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }

  Future<void> changeConsumedFoodCount(
    double deltaCount,
    ConsumedDietFood food,
    DateTime dateTime,
  ) async {
    if (deltaCount == 0) return;

    final dayDocRef = _dayDocument(dateTime);
    final foodDocRef = _consumedCollection(dateTime).doc(food.uuid);
    final deltaCalories = food.calories * deltaCount;

    AppLogger.d("FirestoreConsumedDietFoodService: Changing consumed count by $deltaCount (id: ${food.uuid})");

    await _db.runTransaction((transaction) async {
      final dailySnapshot = await transaction.get(dayDocRef);
      final foodSnapshot = await transaction.get(foodDocRef);

      if (foodSnapshot.exists) {
        final currentCount = (foodSnapshot.data()?['count'] ?? 0.0).toDouble();
        final nextCount = currentCount + deltaCount;

        if (nextCount <= 0) {
          transaction.delete(foodDocRef);
        } else {
          transaction.update(foodDocRef, {
            'count': FieldValue.increment(deltaCount),
            FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
          });
        }
      } else if (deltaCount > 0) {
        final map = <String, dynamic>{
          'count': deltaCount,
          'foodStats': {'calories': food.calories},
          'timestamp': Timestamp.now(),
          FirestoreConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
          FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
        };

        transaction.set(foodDocRef, map);
      }

      transaction.set(
        dayDocRef,
        {
          if (!dailySnapshot.exists)
            FirestoreConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
          FirestoreConstants.fieldFoodStats: {
            FirestoreConstants.fieldCalories: FieldValue.increment(deltaCalories),
            FirestoreConstants.fieldVersion: 1,
          },
          FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }
}
