import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../core/helpers/timestamp_helper.dart';
import '../../../core/utils/logger.dart';
import '../../drift/local_database.dart';
import 'constants.dart';

class FirestoreCalorieGoalHistoryService {
  FirestoreCalorieGoalHistoryService._();

  static final instance = FirestoreCalorieGoalHistoryService._();

  String? get userId => FirebaseAuth.instance.currentUser?.uid;

  FirebaseFirestore? get _db {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>>? get _goalHistoryCollection {
    final uid = userId;
    final db = _db;
    if (db == null || uid == null) return null;
    return db
        .collection(FirestoreConstants.colUsers)
        .doc(uid)
        .collection(FirestoreConstants.colCalorieGoalHistory);
  }

  Future<void> pushGoalRuleToCloud(CalorieGoalHistoryEntry entry) async {
    final col = _goalHistoryCollection;
    if (col == null) return;

    await col.doc(entry.effectiveDate).set({
      'effectiveDate': entry.effectiveDate,
      'minimumGoalCalories': entry.minimumGoalCalories,
      'maximumGoalCalories': entry.maximumGoalCalories,
      'exceededCalories': entry.exceededCalories,
      'maxCalories': entry.maxCalories,
      'updatedAt': Timestamp.fromDate(entry.updatedAt),
      FirestoreConstants.fieldLastUpdatedAt: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteRemoteRulesNotIn(Set<String> keepDates) async {
    final col = _goalHistoryCollection;
    final db = _db;
    if (col == null || db == null) return;

    final snapshot = await col.get();
    final toDelete = snapshot.docs
        .where((doc) => !keepDates.contains(doc.id))
        .toList(growable: false);

    if (toDelete.isEmpty) return;

    for (var i = 0; i < toDelete.length; i += 500) {
      final chunk = toDelete.sublist(
        i,
        i + 500 > toDelete.length ? toDelete.length : i + 500,
      );
      final batch = db.batch();
      for (final doc in chunk) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    AppLogger.d(
      "FirestoreCalorieGoalHistoryService: Deleted ${toDelete.length} stale remote calorie goal rule(s).",
    );
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      getRemoteGoalRules() async {
    final col = _goalHistoryCollection;
    if (col == null) return [];
    final snapshot = await col.get();
    return snapshot.docs;
  }

  Stream<List<Map<String, dynamic>>> watchRemoteChanges(int sessionStartTime) {
    final col = _goalHistoryCollection;
    if (col == null) return const Stream.empty();

    final sessionDateTime =
        DateTime.fromMillisecondsSinceEpoch(sessionStartTime);

    return col.snapshots().map((snapshot) {
      final List<Map<String, dynamic>> changes = [];
      for (final change in snapshot.docChanges) {
        final doc = change.doc;
        if (change.type == DocumentChangeType.removed) {
          changes.add({
            'id': doc.id,
            'effectiveDate': doc.id,
            '_isDeleted': true,
          });
          continue;
        }

        final data = doc.data();
        if (data == null) continue;

        final rawTs = data[FirestoreConstants.fieldLastUpdatedAt] ??
            data['updatedAt'];
        final dt = TimestampHelper.parseToDateTime(rawTs);
        if (dt != null && !dt.isAfter(sessionDateTime)) {
          continue;
        }

        final copy = Map<String, dynamic>.from(data);
        copy['id'] = doc.id;
        changes.add(copy);
      }
      return changes;
    });
  }
}
