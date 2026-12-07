import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/helpers/timestamp_helper.dart';
import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
import 'constants.dart';

class FirestoreDepositoryDietFoodService {
  FirestoreDepositoryDietFoodService._();

  static final instance = FirestoreDepositoryDietFoodService._();

  String? get userId => FirebaseAuth.instance.currentUser?.uid;

  FirebaseFirestore? get _db {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>>? get _depositoryFoodCollection {
    final uid = userId;
    final db = _db;
    if (db == null || uid == null) return null;
    return db
        .collection(FirestoreConstants.colUsers)
        .doc(uid)
        .collection(FirestoreConstants.colGlobalFoodList);
  }

  Stream<List<DepositoryFood>> watchDepositoryFoodList() {
    final col = _depositoryFoodCollection;
    if (col == null) return Stream.value([]);
    return col.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        final rawTs = data['timestamp'] ?? data['createdAt'] ?? data['lastUpdatedAt'];
        final ts = TimestampHelper.parseToDateTime(rawTs) ?? DateTime.now();
        final del = TimestampHelper.parseToDateTime(data['deletedAt']);

        return DepositoryFood(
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

  Future<void> addDepositoryFoodList(String uuid, String name, double calories, double weight) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreDepositoryDietFoodService: Adding depository food '$name' ($weight g) with $calories kcal (id: $uuid)");
    await col.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      'deletedAt': null,
      'isHardDeleted': false,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<void> addDepositoryFoodToCloud(
    String uuid,
    String name,
    double calories,
    double weight, {
    DateTime? deletedAt,
    bool isHardDeleted = false,
  }) async {
    final col = _depositoryFoodCollection;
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
    final col = _depositoryFoodCollection;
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
      AppLogger.d("FirestoreDepositoryDietFoodService: Pushed ${chunk.length} tombstones to cloud.");
    }
  }

  Future<void> deleteFromDepositoryFoodList(String id) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreDepositoryDietFoodService: Deleting food item from depository food catalog (id: $id)");
    await col.doc(id).delete();
  }

  Future<void> deleteFromDepositoryFromCloud(String id) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    await col.doc(id).delete();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteDepositoryFoods() async {
    final col = _depositoryFoodCollection;
    if (col == null) return [];
    final snapshot = await col.get();
    return snapshot.docs;
  }

  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> watchRemoteChanges(int sessionStartTime) {
    final col = _depositoryFoodCollection;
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

  Future<void> updateInDepositoryFoodListItem(String id, String name, double calories, double weight) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreDepositoryDietFoodService: Updating depository food item '$name' (id: $id)");
    await col.doc(id).update({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<void> upsertDepositoryFood(String uuid, String name, double calories, double weight) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreDepositoryDietFoodService: Upserting depository food item '$name' (id: $uuid)");
    await col.doc(uuid).set({
      'name': name,
      'foodStats': {'calories': calories, 'weight': weight},
      'deletedAt': null,
      'isHardDeleted': false,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
