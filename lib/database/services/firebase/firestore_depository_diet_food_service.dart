import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
import '../../mappers/food_cloud_mapper.dart';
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
        final parsed = FoodCloudMapper.parseDepositoryFood(
          Map<String, dynamic>.from(doc.data()),
          fallbackId: doc.id,
          skipEmptyName: false,
          logContext: 'FirestoreDepositoryDietFoodService',
        )!;
        final ts = parsed.createdAt ?? parsed.updatedAt ?? DateTime.now();

        return DepositoryFood(
          uuid: parsed.uuid,
          name: parsed.name,
          description: parsed.description,
          calories: parsed.calories,
          measurementValue: parsed.measurementValue,
          measurementType: parsed.measurementType,
          price: parsed.price,
          currency: parsed.currency,
          version: parsed.version ?? 0,
          createdAt: ts,
          updatedAt: parsed.updatedAt ?? ts,
          deletedAt: parsed.deletedAt,
          isHardDeleted: parsed.isHardDeleted,
          cloudSyncStatus: 0,
        );
      }).toList();
    });
  }

  Future<void> addDepositoryFoodList(
    String uuid,
    String name,
    double calories,
    double measurementValue, {
    String description = '',
    String measurementType = 'g',
    double price = 0.0,
    String currency = '₹',
  }) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreDepositoryDietFoodService: Adding depository food '$name' ($measurementValue $measurementType) with $calories kcal (id: $uuid)");
    await col.doc(uuid).set({
      'name': name,
      'description': description,
      'foodStats': {
        'calories': calories,
        'measurementValue': measurementValue,
        'measurementType': measurementType,
        'price': price,
        'currency': currency,
      },
      'deletedAt': null,
      'isHardDeleted': false,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<void> addDepositoryFoodToCloud(
    String uuid,
    String name,
    double calories,
    double measurementValue, {
    String description = '',
    String measurementType = 'g',
    double price = 0.0,
    String currency = '₹',
    DateTime? deletedAt,
    bool isHardDeleted = false,
  }) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    await col.doc(uuid).set({
      'name': name,
      'description': description,
      'foodStats': {
        'calories': calories,
        'measurementValue': measurementValue,
        'measurementType': measurementType,
        'price': price,
        'currency': currency,
      },
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt) : null,
      'isHardDeleted': isHardDeleted,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> pushDepositoryFoodsBatch(
    List<DepositoryFood> foods, {
    bool Function()? shouldContinue,
  }) async {
    final col = _depositoryFoodCollection;
    final db = _db;
    if (col == null || db == null || foods.isEmpty) return;

    for (var i = 0; i < foods.length; i += 500) {
      if (shouldContinue != null && !shouldContinue()) return;
      final end = i + 500 > foods.length ? foods.length : i + 500;
      final chunk = foods.sublist(i, end);
      final batch = db.batch();

      for (final food in chunk) {
        batch.set(
          col.doc(food.uuid),
          {
            'name': food.name,
            'description': food.description,
            'foodStats': FoodCloudMapper.toFoodStatsMap(
              calories: food.calories,
              measurementValue: food.measurementValue,
              measurementType: food.measurementType,
              price: food.price,
              currency: food.currency,
            ),
            'updatedAt': Timestamp.fromDate(food.updatedAt),
            FirestoreConstants.fieldVersion: food.version,
            'deletedAt': food.deletedAt != null ? Timestamp.fromDate(food.deletedAt!) : null,
            'isHardDeleted': false,
            FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }

      await batch.commit();
      AppLogger.d("FirestoreDepositoryDietFoodService: Pushed batch of ${chunk.length} depository foods to cloud.");
    }
  }

  Future<void> pushTombstones(
    List<Map<String, dynamic>> tombstoneItems, {
    bool Function()? shouldContinue,
  }) async {
    final col = _depositoryFoodCollection;
    final db = _db;
    if (col == null || db == null || tombstoneItems.isEmpty) return;
    for (var i = 0; i < tombstoneItems.length; i += 500) {
      if (shouldContinue != null && !shouldContinue()) return;
      final chunk = tombstoneItems.sublist(i, i + 500 > tombstoneItems.length ? tombstoneItems.length : i + 500);
      final batch = db.batch();

      for (final item in chunk) {
        final docUuid = item['uuid'] as String;
        final docRef = col.doc(docUuid);
        final updatedAt = item['updatedAt'];
        final version = item['version'];

        final tombstoneData = <String, dynamic>{
          'id': docUuid,
          'name': item['name'] ?? '',
          'isHardDeleted': true,
          'deletedAt': item['deletedAt'] != null
              ? (item['deletedAt'] is DateTime ? Timestamp.fromDate(item['deletedAt']) : item['deletedAt'])
              : FieldValue.serverTimestamp(),
          if (updatedAt is DateTime) 'updatedAt': Timestamp.fromDate(updatedAt),
          if (version is int) FirestoreConstants.fieldVersion: version,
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

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteDepositoryFoods({
    int? sinceEpochMs,
  }) async {
    final col = _depositoryFoodCollection;
    if (col == null) return [];
    final Query<Map<String, dynamic>> query = (sinceEpochMs != null && sinceEpochMs > 0)
        ? col.where(
            FirestoreConstants.fieldLastUpdatedAt,
            isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(sinceEpochMs),
          )
        : col;
    final snapshot = await query.get();
    AppLogger.d(
      "FirestoreDepositoryDietFoodService: getRemoteDepositoryFoods fetched ${snapshot.docs.length} docs (since: ${sinceEpochMs ?? 0})",
    );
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

  Future<void> updateInDepositoryFoodListItem(
    String id,
    String name,
    double calories,
    double measurementValue, {
    String description = '',
    String measurementType = 'g',
    double price = 0.0,
    String currency = '₹',
  }) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreDepositoryDietFoodService: Updating depository food item '$name' (id: $id)");
    await col.doc(id).update({
      'name': name,
      'description': description,
      'foodStats': {
        'calories': calories,
        'measurementValue': measurementValue,
        'measurementType': measurementType,
        'price': price,
        'currency': currency,
      },
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<void> upsertDepositoryFood(
    String uuid,
    String name,
    double calories,
    double measurementValue, {
    String description = '',
    String measurementType = 'g',
    double price = 0.0,
    String currency = '₹',
  }) async {
    final col = _depositoryFoodCollection;
    if (col == null) return;
    AppLogger.d("FirestoreDepositoryDietFoodService: Upserting depository food item '$name' (id: $uuid)");
    await col.doc(uuid).set({
      'name': name,
      'description': description,
      'foodStats': {
        'calories': calories,
        'measurementValue': measurementValue,
        'measurementType': measurementType,
        'price': price,
        'currency': currency,
      },
      'deletedAt': null,
      'isHardDeleted': false,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
