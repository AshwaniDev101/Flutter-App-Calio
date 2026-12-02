import 'package:calio/database/services/firebase/constants.dart';
import 'package:calio/core/helpers/date_time_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';

class FirestoreConsumedDietFoodService {
  FirestoreConsumedDietFoodService._();

  static final instance = FirestoreConsumedDietFoodService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final String _userId = 'user1';

  DocumentReference<Map<String, dynamic>> _dayDocument(DateTime date) {
    final dateKey = DateTimeHelper.toIsoDateString(date);
    return _db
        .collection(FirestoreConstants.colUsers)
        .doc(_userId)
        .collection('daily_stats')
        .doc(dateKey);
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
          final globalFoodId = data['globalFoodId'] as String?;
          final name = data['name'] as String? ?? '';
          final quantity = (data['quantity'] as num?)?.toDouble() ?? (data['count'] as num?)?.toDouble() ?? 1.0;
          final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0;
          final weight = (data['foodStats']?['weight'] as num?)?.toDouble() ?? (data['weight'] as num?)?.toDouble() ?? 0.0;
          final rawTs = data['consumedAt'] ?? data['timestamp'] ?? data['createdAt'] ?? data['lastUpdatedAt'];
          final ts = (rawTs is Timestamp) ? rawTs : Timestamp.now();

          list.add(
            ConsumedDietFood(
              uuid: doc.id,
              globalFoodId: globalFoodId,
              name: name,
              quantity: quantity,
              calories: calories,
              weight: weight,
              consumedAt: ts.toDate(),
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
    required String? globalFoodId,
    required String name,
    required double quantity,
    required double calories,
    required double weight,
    required DateTime consumedAt,
  }) async {
    final dayRef = _dayDocument(consumedAt);
    final colRef = dayRef.collection(FirestoreConstants.colConsumedList);

    await colRef.doc(uuid).set({
      'globalFoodId': globalFoodId,
      'name': name,
      'quantity': quantity,
      'foodStats': {'calories': calories, 'weight': weight},
      'consumedAt': Timestamp.fromDate(consumedAt),
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteConsumedFoodFromCloud(String uuid, DateTime date) async {
    final dayRef = _dayDocument(date);
    await dayRef.collection(FirestoreConstants.colConsumedList).doc(uuid).delete();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteConsumedFoods() async {
    final now = DateTime.now();
    final col = _consumedCollection(now);
    final snapshot = await col.get();
    return snapshot.docs;
  }
}
