import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/helpers/timestamp_helper.dart';
import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
import 'constants.dart';

class FirestoreGlobalDietFoodService {
  FirestoreGlobalDietFoodService._();

  static final instance = FirestoreGlobalDietFoodService._();

  String? get userId => FirebaseAuth.instance.currentUser?.uid;

  FirebaseFirestore? get _db {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>>? get _globalFoodCollection {
    final uid = userId;
    final db = _db;
    if (db == null || uid == null) return null;
    return db
        .collection(FirestoreConstants.colUsers)
        .doc(uid)
        .collection(FirestoreConstants.colGlobalFoodList);
  }

  Stream<List<GlobalFood>> watchGlobalFoodList() {
    final col = _globalFoodCollection;
    if (col == null) return Stream.value([]);
    return col.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        final rawTs = data['timestamp'] ?? data['createdAt'] ?? data['lastUpdatedAt'];
        final ts = TimestampHelper.parseToDateTime(rawTs) ?? DateTime.now();
        final del = TimestampHelper.parseToDateTime(data['deletedAt']);

        return GlobalFood(
          uuid: doc.id,
          name: data['name'] ?? '',
          calories: (data['foodStats']?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0,
          weight: (data['foodStats']?['weight'] as num?)?.toDouble() ?? (data['weight'] as num?)?.toDouble() ?? 0.0,
          version: data['version'] ?? 0,
          createdAt: ts,
          updatedAt: ts,
          deletedAt: del,
          isHardDeleted: data['isHardDeleted'] as bool? ?? false,
          cloudSyncStatus: 0,
        );
      }).toList();
    });
  }

  Future<void> addGlobalFoodList(String uuid, String name, double calories, double weight) async {
    final col = _globalFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreGlobalDietFoodService: Adding global food '$name' ($weight g) with $calories kcal (id: $uuid)");
    await col.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      'deletedAt': null,
      'isHardDeleted': false,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<void> addGlobalFoodToCloud(
    String uuid,
    String name,
    double calories,
    double weight, {
    DateTime? deletedAt,
    bool isHardDeleted = false,
  }) async {
    final col = _globalFoodCollection;
    if (col == null) return;
    await col.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt) : null,
      'isHardDeleted': isHardDeleted,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> pushTombstones(List<Map<String, dynamic>> tombstoneItems) async {
    final col = _globalFoodCollection;
    final db = _db;
    if (col == null || db == null || tombstoneItems.isEmpty) return;
    for (var i = 0; i < tombstoneItems.length; i += 500) {
      final chunk = tombstoneItems.sublist(i, i + 500 > tombstoneItems.length ? tombstoneItems.length : i + 500);
      final batch = db.batch();

      for (final item in chunk) {
        final docUuid = item['uuid'] as String;
        final docRef = col.doc(docUuid);

        final tombstoneData = <String, dynamic>{
          'id': docUuid,
          'name': item['name'] ?? '',
          'isHardDeleted': true,
          'deletedAt': item['deletedAt'] != null
              ? (item['deletedAt'] is DateTime ? Timestamp.fromDate(item['deletedAt']) : item['deletedAt'])
              : FieldValue.serverTimestamp(),
          FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
        };

        batch.set(docRef, tombstoneData, SetOptions(merge: true));
      }

      await batch.commit();
      AppLogger.d("FirestoreGlobalDietFoodService: Pushed ${chunk.length} tombstones to cloud.");
    }
  }

  Future<void> deleteFromGlobalFoodList(String id) async {
    final col = _globalFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreGlobalDietFoodService: Deleting food item from global food catalog (id: $id)");
    await col.doc(id).delete();
  }

  Future<void> deleteFromGlobalFromCloud(String id) async {
    final col = _globalFoodCollection;
    if (col == null) return;
    await col.doc(id).delete();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteGlobalFoods() async {
    final col = _globalFoodCollection;
    if (col == null) return [];
    final snapshot = await col.get();
    return snapshot.docs;
  }

  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> watchRemoteChanges(int sessionStartTime) {
    final col = _globalFoodCollection;
    if (col == null) return const Stream.empty();

    final sessionTimestamp = Timestamp.fromMillisecondsSinceEpoch(sessionStartTime);

    return col
        .where(FirestoreConstants.fieldLastUpdatedAt, isGreaterThan: sessionTimestamp)
        .snapshots()
        .map(
          (snapshot) => snapshot.docChanges
              .where((change) => change.type != DocumentChangeType.removed)
              .map((change) => change.doc)
              .toList(),
        );
  }

  Future<void> updateInGlobalFoodListItem(String id, String name, double calories, double weight) async {
    final col = _globalFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreGlobalDietFoodService: Updating global food item '$name' (id: $id)");
    await col.doc(id).update({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<void> upsertGlobalFood(String uuid, String name, double calories, double weight) async {
    final col = _globalFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreGlobalDietFoodService: Upserting global food item '$name' (id: $uuid)");
    await col.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      'deletedAt': null,
      'isHardDeleted': false,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
