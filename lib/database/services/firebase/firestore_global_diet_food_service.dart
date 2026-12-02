import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/logger.dart';
import '../../../models/diet_food.dart';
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

  Stream<List<DietFood>> watchGlobalFoodList() {
    return _globalFoodCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        return DietFood.fromMap(data);
      }).toList();
    });
  }

  Future<void> addGlobalFoodList(DietFood food) async {
    AppLogger.d("FirestoreGlobalDietFoodService: Adding global food '${food.name}' with ${food.foodStats.calories} kcal (id: ${food.id})");
    final map = food.toMap()..remove('id');
    await _globalFoodCollection.doc(food.id).set(map);
  }

  Future<void> addGlobalFoodToCloud(String uuid, String name, double calories) async {
    await _globalFoodCollection.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories},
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

  Future<void> updateInGlobalFoodListItem(String id, DietFood food) async {
    AppLogger.d("FirestoreGlobalDietFoodService: Updating global food item '${food.name}' (id: $id)");
    final map = food.toMap()..remove('id');
    await _globalFoodCollection.doc(id).update(map);
  }

  Future<void> upsertGlobalFood(DietFood food) async {
    AppLogger.d("FirestoreGlobalDietFoodService: Upserting global food item '${food.name}' (id: ${food.id})");
    final map = food.toMap()..remove('id');
    await _globalFoodCollection.doc(food.id).set(map, SetOptions(merge: true));
  }
}
