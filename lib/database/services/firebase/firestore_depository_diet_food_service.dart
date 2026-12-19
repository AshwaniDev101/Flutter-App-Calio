import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
import '../../mappers/food_cloud_mapper.dart';
import 'batch_push_helper.dart';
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

  Future<BatchPushResult> pushDepositoryFoodsBatch(
    List<DepositoryFood> foods, {
    bool Function()? shouldContinue,
  }) async {
    final col = _depositoryFoodCollection;
    final db = _db;
    if (col == null || db == null || foods.isEmpty) {
      return const BatchPushResult();
    }

    final writes = foods
        .map<FirestoreBatchWrite>(
          (food) => (
            uuid: food.uuid,
            docRef: col.doc(food.uuid),
            data: <String, dynamic>{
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
          ),
        )
        .toList(growable: false);

    final result = await commitWithPoisonPillFallback(
      db: db,
      writes: writes,
      logContext: 'FirestoreDepositoryDietFoodService',
      shouldContinue: shouldContinue,
    );
    AppLogger.d(
      "FirestoreDepositoryDietFoodService: Pushed ${result.succeededUuids.length}/${foods.length} depository foods (${result.failedUuids.length} failed).",
    );
    return result;
  }

  Future<BatchPushResult> pushTombstones(
    List<Map<String, dynamic>> tombstoneItems, {
    bool Function()? shouldContinue,
  }) async {
    final col = _depositoryFoodCollection;
    final db = _db;
    if (col == null || db == null || tombstoneItems.isEmpty) {
      return const BatchPushResult();
    }

    final writes = tombstoneItems.map<FirestoreBatchWrite>((item) {
      final docUuid = item['uuid'] as String;
      final updatedAt = item['updatedAt'];
      final version = item['version'];

      return (
        uuid: docUuid,
        docRef: col.doc(docUuid),
        data: <String, dynamic>{
          'id': docUuid,
          'name': item['name'] ?? '',
          'isHardDeleted': true,
          'deletedAt': item['deletedAt'] != null
              ? (item['deletedAt'] is DateTime ? Timestamp.fromDate(item['deletedAt']) : item['deletedAt'])
              : FieldValue.serverTimestamp(),
          if (updatedAt is DateTime) 'updatedAt': Timestamp.fromDate(updatedAt),
          if (version is int) FirestoreConstants.fieldVersion: version,
          FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
        },
      );
    }).toList(growable: false);

    final result = await commitWithPoisonPillFallback(
      db: db,
      writes: writes,
      logContext: 'FirestoreDepositoryDietFoodService(tombstones)',
      shouldContinue: shouldContinue,
    );
    AppLogger.d(
      "FirestoreDepositoryDietFoodService: Pushed ${result.succeededUuids.length}/${tombstoneItems.length} tombstones (${result.failedUuids.length} failed).",
    );
    return result;
  }

  Future<int> compactExpiredTombstones(DateTime cutoff) async {
    final db = _db;
    final col = _depositoryFoodCollection;
    if (db == null || col == null) return 0;
    return compactRemoteTombstones(
      db: db,
      col: col,
      cutoff: cutoff,
      logContext: 'FirestoreDepositoryDietFoodService',
    );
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
            isGreaterThanOrEqualTo: Timestamp.fromMillisecondsSinceEpoch(sinceEpochMs),
          )
        : col;
    final snapshot = await query.get();
    AppLogger.d(
      "FirestoreDepositoryDietFoodService: getRemoteDepositoryFoods fetched ${snapshot.docs.length} docs (since: ${sinceEpochMs ?? 0})",
    );
    return snapshot.docs;
  }

  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> watchRemoteChanges(int cursorMs) {
    final col = _depositoryFoodCollection;
    if (col == null) return const Stream.empty();

    final Query<Map<String, dynamic>> query = cursorMs > 0
        ? col.where(
            FirestoreConstants.fieldLastUpdatedAt,
            isGreaterThanOrEqualTo: Timestamp.fromMillisecondsSinceEpoch(cursorMs),
          )
        : col;

    return query.snapshots().map(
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
