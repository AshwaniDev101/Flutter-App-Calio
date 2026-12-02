import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
import 'constants.dart';

class FirestoreGlobalDietFoodService {
  FirestoreGlobalDietFoodService._();

  static final instance = FirestoreGlobalDietFoodService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final String userId = 'user1';

  CollectionReference<Map<String, dynamic>> get _globalFoodCollection {
    return _db
        .collection(FirestoreConstants.colUsers)
        .doc(userId)
        .collection(FirestoreConstants.colGlobalFoodList);
  }

  Stream<List<GlobalDietFood>> watchGlobalFoodList() {
    return _globalFoodCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        final rawTs = data['timestamp'] ?? data['createdAt'] ?? data['lastUpdatedAt'];
        final ts = (rawTs is Timestamp) ? rawTs : Timestamp.now();

        return GlobalDietFood(
          uuid: doc.id,
          name: data['name'] ?? '',
          calories: (data['foodStats']?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0,
          weight: (data['foodStats']?['weight'] as num?)?.toDouble() ?? (data['weight'] as num?)?.toDouble() ?? 0.0,
          version: data['version'] ?? 0,
          createdAt: ts.toDate(),
          updatedAt: ts.toDate(),
          deletedAt: null,
          isHardDeleted: false,
          cloudSyncStatus: 0,
        );
      }).toList();
    });
  }

  Future<void> addGlobalFoodList(String uuid, String name, double calories, double weight) async {
    AppLogger.d("FirestoreGlobalDietFoodService: Adding global food '$name' ($weight g) with $calories kcal (id: $uuid)");
    await _globalFoodCollection.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<void> addGlobalFoodToCloud(String uuid, String name, double calories, double weight) async {
    await _globalFoodCollection.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteFromGlobalFoodList(String id) async {
    AppLogger.d("FirestoreGlobalDietFoodService: Deleting food item from global food catalog (id: $id)");
    await _globalFoodCollection.doc(id).delete();
  }

  Future<void> deleteFromGlobalFromCloud(String id) async {
    await _globalFoodCollection.doc(id).delete();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteGlobalFoods() async {
    final snapshot = await _globalFoodCollection.get();
    return snapshot.docs;
  }

  Future<void> updateInGlobalFoodListItem(String id, String name, double calories, double weight) async {
    AppLogger.d("FirestoreGlobalDietFoodService: Updating global food item '$name' (id: $id)");
    await _globalFoodCollection.doc(id).update({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<void> upsertGlobalFood(String uuid, String name, double calories, double weight) async {
    AppLogger.d("FirestoreGlobalDietFoodService: Upserting global food item '$name' (id: $uuid)");
    await _globalFoodCollection.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
