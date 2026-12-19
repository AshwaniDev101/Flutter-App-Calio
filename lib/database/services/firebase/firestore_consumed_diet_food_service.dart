import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
import '../../mappers/food_cloud_mapper.dart';
import 'batch_push_helper.dart';
import 'constants.dart';

class FirestoreConsumedDietFoodService {
  FirestoreConsumedDietFoodService._();

  static final instance = FirestoreConsumedDietFoodService._();

  static const int _maxBatchSize = 500;

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  FirebaseFirestore? get _db {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>>? get _userConsumedCollection {
    final uid = _userId;
    final db = _db;
    if (db == null || uid == null) return null;
    return db
        .collection(FirestoreConstants.colUsers)
        .doc(uid)
        .collection(FirestoreConstants.colConsumedList);
  }

  Stream<List<ConsumedFoodHistoryEntry>> watchConsumedFood(DateTime dateTime) {
    final col = _userConsumedCollection;
    if (col == null) return Stream.value([]);

    final dayStart = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    return col
        .where('consumedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('consumedAt', isLessThan: Timestamp.fromDate(dayEnd))
        .snapshots()
        .map((snapshot) {
      final List<ConsumedFoodHistoryEntry> list = [];

      for (final doc in snapshot.docs) {
        try {
          final parsed = FoodCloudMapper.parseConsumedFood(
            Map<String, dynamic>.from(doc.data()),
            fallbackId: doc.id,
            skipEmptyName: false,
            logContext: 'FirestoreConsumedDietFoodService',
          );
          if (parsed == null) continue;
          final ts = parsed.consumedAt;
          final updatedAt = parsed.updatedAt ?? ts;

          list.add(
            ConsumedFoodHistoryEntry(
              uuid: parsed.uuid,
              depositoryFoodId: parsed.depositoryFoodId,
              name: parsed.name,
              description: parsed.description,
              quantity: parsed.quantity,
              calories: parsed.calories,
              measurementValue: parsed.measurementValue,
              measurementType: parsed.measurementType,
              price: parsed.price,
              currency: parsed.currency,
              consumedAt: ts,
              version: parsed.version ?? 0,
              createdAt: ts,
              updatedAt: updatedAt,
              deletedAt: parsed.deletedAt,
              isHardDeleted: parsed.isHardDeleted,
              cloudSyncStatus: 0,
            ),
          );
        } catch (e, st) {
          AppLogger.e('FirestoreConsumedDietFoodService: ConsumedFoodHistoryEntry parse failed (id: ${doc.id})', error: e, stack: st);
        }
      }

      return list;
    });
  }

  Map<String, dynamic> _toFirestoreData({
    required String? depositoryFoodId,
    required String name,
    String description = '',
    required double quantity,
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
    required DateTime consumedAt,
    DateTime? updatedAt,
    int? version,
    DateTime? deletedAt,
    bool isHardDeleted = false,
  }) {
    return {
      'depositoryFoodId': depositoryFoodId,
      'name': name,
      'description': description,
      'quantity': quantity,
      'foodStats': FoodCloudMapper.toFoodStatsMap(
        calories: calories,
        measurementValue: measurementValue,
        measurementType: measurementType,
        price: price,
        currency: currency,
      ),
      'consumedAt': Timestamp.fromDate(consumedAt),
      if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt),
      FirestoreConstants.fieldVersion: ?version,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt) : null,
      'isHardDeleted': isHardDeleted,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    };
  }

  Future<void> pushConsumedFoodToCloud({
    required String uuid,
    required String? depositoryFoodId,
    required String name,
    String description = '',
    required double quantity,
    required double calories,
    required double measurementValue,
    required String measurementType,
    required double price,
    required String currency,
    required DateTime consumedAt,
    DateTime? updatedAt,
    int? version,
    DateTime? deletedAt,
    bool isHardDeleted = false,
  }) async {
    final colRef = _userConsumedCollection;
    if (colRef == null) return;

    await colRef.doc(uuid).set(
          _toFirestoreData(
            depositoryFoodId: depositoryFoodId,
            name: name,
            description: description,
            quantity: quantity,
            calories: calories,
            measurementValue: measurementValue,
            measurementType: measurementType,
            price: price,
            currency: currency,
            consumedAt: consumedAt,
            updatedAt: updatedAt,
            version: version,
            deletedAt: deletedAt,
            isHardDeleted: isHardDeleted,
          ),
          SetOptions(merge: true),
        );
  }

  Future<BatchPushResult> pushConsumedFoodsBatch(
    List<ConsumedFoodHistoryEntry> items, {
    bool Function()? shouldContinue,
  }) async {
    final db = _db;
    final colRef = _userConsumedCollection;
    if (db == null || colRef == null || items.isEmpty) {
      return const BatchPushResult();
    }

    final writes = items
        .map<FirestoreBatchWrite>(
          (item) => (
            uuid: item.uuid,
            docRef: colRef.doc(item.uuid),
            data: _toFirestoreData(
              depositoryFoodId: item.depositoryFoodId,
              name: item.name,
              description: item.description,
              quantity: item.quantity,
              calories: item.calories,
              measurementValue: item.measurementValue,
              measurementType: item.measurementType,
              price: item.price,
              currency: item.currency,
              consumedAt: item.consumedAt,
              updatedAt: item.updatedAt,
              version: item.version,
              deletedAt: item.deletedAt,
              isHardDeleted: false,
            ),
          ),
        )
        .toList(growable: false);

    final result = await commitWithPoisonPillFallback(
      db: db,
      writes: writes,
      logContext: 'FirestoreConsumedDietFoodService',
      shouldContinue: shouldContinue,
      maxBatchSize: _maxBatchSize,
    );
    AppLogger.d(
      "FirestoreConsumedDietFoodService: Pushed ${result.succeededUuids.length}/${items.length} consumed items (${result.failedUuids.length} failed).",
    );
    return result;
  }

  Future<BatchPushResult> pushTombstones(
    List<Map<String, dynamic>> tombstoneItems, {
    bool Function()? shouldContinue,
  }) async {
    final db = _db;
    final colRef = _userConsumedCollection;
    if (db == null || colRef == null || tombstoneItems.isEmpty) {
      return const BatchPushResult();
    }

    final writes = tombstoneItems.map<FirestoreBatchWrite>((item) {
      final docUuid = item['uuid'] as String;
      final updatedAt = item['updatedAt'];
      final version = item['version'];

      return (
        uuid: docUuid,
        docRef: colRef.doc(docUuid),
        data: <String, dynamic>{
          'id': docUuid,
          'isHardDeleted': true,
          'deletedAt': FieldValue.serverTimestamp(),
          if (updatedAt is DateTime) 'updatedAt': Timestamp.fromDate(updatedAt),
          if (version is int) FirestoreConstants.fieldVersion: version,
          FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
        },
      );
    }).toList(growable: false);

    final result = await commitWithPoisonPillFallback(
      db: db,
      writes: writes,
      logContext: 'FirestoreConsumedDietFoodService(tombstones)',
      shouldContinue: shouldContinue,
      maxBatchSize: _maxBatchSize,
    );
    AppLogger.d(
      "FirestoreConsumedDietFoodService: Pushed ${result.succeededUuids.length}/${tombstoneItems.length} tombstones (${result.failedUuids.length} failed).",
    );
    return result;
  }

  Future<int> compactExpiredTombstones(DateTime cutoff) async {
    final db = _db;
    final col = _userConsumedCollection;
    if (db == null || col == null) return 0;
    return compactRemoteTombstones(
      db: db,
      col: col,
      cutoff: cutoff,
      logContext: 'FirestoreConsumedDietFoodService',
    );
  }

  Future<void> deleteConsumedFoodFromCloud(String uuid, DateTime date) async {
    final colRef = _userConsumedCollection;
    if (colRef == null) return;
    await colRef.doc(uuid).delete();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteConsumedFoods({
    int? sinceEpochMs,
  }) async {
    final col = _userConsumedCollection;
    if (col == null) {
      AppLogger.w("FirestoreConsumedDietFoodService: getRemoteConsumedFoods skipped - db or uid is null");
      return [];
    }
    final Query<Map<String, dynamic>> query = (sinceEpochMs != null && sinceEpochMs > 0)
        ? col.where(
            FirestoreConstants.fieldLastUpdatedAt,
            isGreaterThanOrEqualTo: Timestamp.fromMillisecondsSinceEpoch(sinceEpochMs),
          )
        : col;
    final snapshot = await query.get();
    AppLogger.d(
      "FirestoreConsumedDietFoodService: getRemoteConsumedFoods fetched ${snapshot.docs.length} docs (since: ${sinceEpochMs ?? 0})",
    );
    return snapshot.docs;
  }

  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> watchRemoteChanges(int cursorMs) {
    final col = _userConsumedCollection;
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
}
