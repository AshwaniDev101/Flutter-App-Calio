import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/helpers/timestamp_helper.dart';
import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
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
          final data = Map<String, dynamic>.from(doc.data());
          final depositoryFoodId = data['depositoryFoodId'] as String? ?? data['globalFoodId'] as String?;
          final name = data['name'] as String? ?? '';
          final description = (data['description'] as String?) ??
              (data['foodStats']?['description'] as String?) ??
              '';
          final quantity = (data['quantity'] as num?)?.toDouble() ?? (data['count'] as num?)?.toDouble() ?? 1.0;
          final calories = (data['foodStats']?['calories'] as num?)?.toDouble() ?? (data['calories'] as num?)?.toDouble() ?? 0.0;
          final measurementValue = (data['foodStats']?['measurementValue'] as num?)?.toDouble() ??
              (data['foodStats']?['weight'] as num?)?.toDouble() ??
              (data['measurementValue'] as num?)?.toDouble() ??
              (data['weight'] as num?)?.toDouble() ??
              0.0;
          final measurementType = (data['foodStats']?['measurementType'] as String?) ??
              (data['measurementType'] as String?) ??
              'g';
          final price = (data['foodStats']?['price'] as num?)?.toDouble() ??
              (data['price'] as num?)?.toDouble() ??
              0.0;
          final currency = (data['foodStats']?['currency'] as String?) ??
              (data['currency'] as String?) ??
              '₹';
          final rawTs = data['consumedAt'] ?? data['timestamp'] ?? data['createdAt'] ?? data['lastUpdatedAt'];
          final ts = TimestampHelper.parseToDateTime(rawTs) ?? DateTime.now();
          final updatedAt = TimestampHelper.parseToDateTime(data['updatedAt'] ?? data[FirestoreConstants.fieldLastUpdatedAt]) ?? ts;
          final del = TimestampHelper.parseToDateTime(data['deletedAt']);

          list.add(
            ConsumedFoodHistoryEntry(
              uuid: doc.id,
              depositoryFoodId: depositoryFoodId,
              name: name,
              description: description,
              quantity: quantity,
              calories: calories,
              measurementValue: measurementValue,
              measurementType: measurementType,
              price: price,
              currency: currency,
              consumedAt: ts,
              version: data['version'] ?? 0,
              createdAt: ts,
              updatedAt: updatedAt,
              deletedAt: del,
              isHardDeleted: data['isHardDeleted'] as bool? ?? false,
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
      'foodStats': {
        'calories': calories,
        'measurementValue': measurementValue,
        'measurementType': measurementType,
        'price': price,
        'currency': currency,
      },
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

  Future<void> pushConsumedFoodsBatch(
    List<ConsumedFoodHistoryEntry> items, {
    bool Function()? shouldContinue,
  }) async {
    final db = _db;
    final colRef = _userConsumedCollection;
    if (db == null || colRef == null || items.isEmpty) return;

    for (var i = 0; i < items.length; i += _maxBatchSize) {
      if (shouldContinue != null && !shouldContinue()) return;
      final end = i + _maxBatchSize > items.length ? items.length : i + _maxBatchSize;
      final chunk = items.sublist(i, end);
      final batch = db.batch();

      for (final item in chunk) {
        final docRef = colRef.doc(item.uuid);
        batch.set(
          docRef,
          _toFirestoreData(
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
          SetOptions(merge: true),
        );
      }

      await batch.commit();
      AppLogger.d("FirestoreConsumedDietFoodService: Pushed batch of ${chunk.length} consumed items to cloud.");
    }
  }

  Future<void> pushTombstones(
    List<Map<String, dynamic>> tombstoneItems, {
    bool Function()? shouldContinue,
  }) async {
    final db = _db;
    final colRef = _userConsumedCollection;
    if (db == null || colRef == null || tombstoneItems.isEmpty) return;

    for (var i = 0; i < tombstoneItems.length; i += _maxBatchSize) {
      if (shouldContinue != null && !shouldContinue()) return;
      final end = i + _maxBatchSize > tombstoneItems.length ? tombstoneItems.length : i + _maxBatchSize;
      final chunk = tombstoneItems.sublist(i, end);
      final batch = db.batch();

      for (final item in chunk) {
        final docUuid = item['uuid'] as String;
        final docRef = colRef.doc(docUuid);
        final updatedAt = item['updatedAt'];

        batch.set(docRef, {
          'id': docUuid,
          'isHardDeleted': true,
          'deletedAt': FieldValue.serverTimestamp(),
          if (updatedAt is DateTime) 'updatedAt': Timestamp.fromDate(updatedAt),
          FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await batch.commit();
      AppLogger.d("FirestoreConsumedDietFoodService: Pushed ${chunk.length} tombstones to cloud.");
    }
  }

  Future<void> deleteConsumedFoodFromCloud(String uuid, DateTime date) async {
    final colRef = _userConsumedCollection;
    if (colRef == null) return;
    await colRef.doc(uuid).delete();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteConsumedFoods() async {
    final col = _userConsumedCollection;
    if (col == null) {
      AppLogger.w("FirestoreConsumedDietFoodService: getRemoteConsumedFoods skipped - db or uid is null");
      return [];
    }
    try {
      final snapshot = await col.get();
      AppLogger.d("FirestoreConsumedDietFoodService: getRemoteConsumedFoods fetched ${snapshot.docs.length} docs");
      return snapshot.docs;
    } catch (e, st) {
      AppLogger.e("FirestoreConsumedDietFoodService: Error fetching remote consumed foods", error: e, stack: st);
      return [];
    }
  }

  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> watchRemoteChanges(int sessionStartTime) {
    final col = _userConsumedCollection;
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
}
