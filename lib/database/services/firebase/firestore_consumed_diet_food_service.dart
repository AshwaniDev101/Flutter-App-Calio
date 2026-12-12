import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/helpers/date_time_helper.dart';
import '../../../../core/helpers/timestamp_helper.dart';
import '../../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
import 'constants.dart';

class FirestoreConsumedDietFoodService {
  FirestoreConsumedDietFoodService._();

  static final instance = FirestoreConsumedDietFoodService._();

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  FirebaseFirestore? get _db {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  DocumentReference<Map<String, dynamic>>? _dayDocument(DateTime date) {
    final uid = _userId;
    final db = _db;
    if (db == null || uid == null) return null;
    final dateKey = DateTimeHelper.toIsoDateString(date);
    return db
        .collection(FirestoreConstants.colUsers)
        .doc(uid)
        .collection('daily_stats')
        .doc(dateKey);
  }

  CollectionReference<Map<String, dynamic>>? _consumedCollection(DateTime date) {
    return _dayDocument(date)?.collection(FirestoreConstants.colConsumedList);
  }

  Stream<List<ConsumedFoodHistoryEntry>> watchConsumedFood(DateTime dateTime) {
    final col = _consumedCollection(dateTime);
    if (col == null) return Stream.value([]);
    return col.snapshots().map((snapshot) {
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
              updatedAt: ts,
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
    DateTime? deletedAt,
    bool isHardDeleted = false,
  }) async {
    final dayRef = _dayDocument(consumedAt);
    if (dayRef == null) return;
    final colRef = dayRef.collection(FirestoreConstants.colConsumedList);

    await colRef.doc(uuid).set({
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
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt) : null,
      'isHardDeleted': isHardDeleted,
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> pushTombstones(List<Map<String, dynamic>> tombstoneItems) async {
    final db = _db;
    if (db == null || tombstoneItems.isEmpty) return;
    final batch = db.batch();

    for (final item in tombstoneItems) {
      final docUuid = item['uuid'] as String;
      final consumedAt = item['consumedAt'] as DateTime? ?? DateTime.now();
      final dayRef = _dayDocument(consumedAt);
      if (dayRef == null) continue;
      final docRef = dayRef.collection(FirestoreConstants.colConsumedList).doc(docUuid);

      batch.set(docRef, {
        'id': docUuid,
        'isHardDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
        FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    await batch.commit();
    AppLogger.d("FirestoreConsumedDietFoodService: Pushed ${tombstoneItems.length} tombstones to cloud.");
  }

  Future<void> deleteConsumedFoodFromCloud(String uuid, DateTime date) async {
    final dayRef = _dayDocument(date);
    if (dayRef == null) return;
    await dayRef.collection(FirestoreConstants.colConsumedList).doc(uuid).delete();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRemoteConsumedFoods() async {
    final uid = _userId;
    final db = _db;
    if (db == null || uid == null) {
      AppLogger.w("FirestoreConsumedDietFoodService: getRemoteConsumedFoods skipped - db or uid is null");
      return [];
    }
    try {
      final snapshot = await db.collectionGroup(FirestoreConstants.colConsumedList).get();
      final userPathSegment = 'users/$uid/';
      final matchedDocs = snapshot.docs.where((doc) => doc.reference.path.contains(userPathSegment)).toList();
      AppLogger.d("FirestoreConsumedDietFoodService: getRemoteConsumedFoods fetched ${snapshot.docs.length} collectionGroup docs, ${matchedDocs.length} matched user '$uid'");
      return matchedDocs;
    } catch (e, st) {
      AppLogger.e("FirestoreConsumedDietFoodService: Error fetching remote consumed foods", error: e, stack: st);
      return [];
    }
  }

  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> watchRemoteChanges(int sessionStartTime) {
    final uid = _userId;
    final db = _db;
    if (db == null || uid == null) return const Stream.empty();

    final userPathSegment = 'users/$uid/';
    final sessionDateTime = DateTime.fromMillisecondsSinceEpoch(sessionStartTime);

    return db
        .collectionGroup(FirestoreConstants.colConsumedList)
        .snapshots()
        .map(
          (snapshot) {
            if (snapshot.docChanges.isNotEmpty) {
              AppLogger.d("FirestoreConsumedDietFoodService: watchRemoteChanges received ${snapshot.docChanges.length} raw changes from collectionGroup stream");
            }
            final result = snapshot.docChanges
                .where((change) => change.type != DocumentChangeType.removed)
                .map((change) => change.doc)
                .where((doc) {
                  final pathMatches = doc.reference.path.contains(userPathSegment);
                  if (!pathMatches) return false;
                  final data = doc.data();
                  if (data == null) return false;
                  final rawTs = data[FirestoreConstants.fieldLastUpdatedAt] ?? data['consumedAt'] ?? data['createdAt'];
                  final dt = TimestampHelper.parseToDateTime(rawTs);
                  if (dt == null) return true;
                  final isAfter = dt.isAfter(sessionDateTime);
                  AppLogger.d("FirestoreConsumedDietFoodService: Stream doc '${doc.id}' (ts: $dt, sessionStart: $sessionDateTime, matches: $isAfter)");
                  return isAfter;
                })
                .toList();

            if (result.isNotEmpty) {
              AppLogger.d("FirestoreConsumedDietFoodService: watchRemoteChanges yielding ${result.length} matched consumed food changes for user '$uid'");
            }
            return result;
          },
        );
  }
}
