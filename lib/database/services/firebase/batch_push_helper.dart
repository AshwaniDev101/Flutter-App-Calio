import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/logger.dart';
import 'constants.dart';

typedef FirestoreBatchWrite = ({
  String uuid,
  DocumentReference<Map<String, dynamic>> docRef,
  Map<String, dynamic> data,
});

class BatchPushResult {
  final List<String> succeededUuids;
  final List<String> failedUuids;
  final Object? lastError;

  const BatchPushResult({
    this.succeededUuids = const [],
    this.failedUuids = const [],
    this.lastError,
  });

  BatchPushResult merge(BatchPushResult other) {
    return BatchPushResult(
      succeededUuids: [...succeededUuids, ...other.succeededUuids],
      failedUuids: [...failedUuids, ...other.failedUuids],
      lastError: other.lastError ?? lastError,
    );
  }
}

/// Returns true for deterministic Firestore document validation errors where
/// falling back from a batch to individual writes can isolate a poison-pill doc.
bool isPoisonPillFirestoreError(Object error) {
  if (error is! FirebaseException) return false;
  return error.code == 'permission-denied' || error.code == 'invalid-argument';
}

/// Commits [writes] in Firestore batches of up to 500. If a batch fails with a
/// deterministic validation error, retries each document individually so one
/// malformed item cannot block the remaining valid items indefinitely.
Future<BatchPushResult> commitWithPoisonPillFallback({
  FirebaseFirestore? db,
  required List<FirestoreBatchWrite> writes,
  required String logContext,
  bool Function()? shouldContinue,
  int maxBatchSize = 500,
  Future<void> Function(List<FirestoreBatchWrite> chunk)? commitBatch,
  Future<void> Function(FirestoreBatchWrite write)? commitSingle,
}) async {
  if (writes.isEmpty) return const BatchPushResult();

  final succeeded = <String>[];
  final failed = <String>[];
  Object? lastError;

  final runBatch = commitBatch ??
      (List<FirestoreBatchWrite> chunk) async {
        final firestore = db;
        if (firestore == null) {
          throw StateError('FirebaseFirestore db is required when commitBatch is omitted.');
        }
        final batch = firestore.batch();
        for (final w in chunk) {
          batch.set(w.docRef, w.data, SetOptions(merge: true));
        }
        await batch.commit();
      };

  final runSingle = commitSingle ??
      (FirestoreBatchWrite w) => w.docRef.set(w.data, SetOptions(merge: true));

  for (var i = 0; i < writes.length; i += maxBatchSize) {
    if (shouldContinue != null && !shouldContinue()) break;
    final end = i + maxBatchSize > writes.length ? writes.length : i + maxBatchSize;
    final chunk = writes.sublist(i, end);

    try {
      await runBatch(chunk);
      succeeded.addAll(chunk.map((w) => w.uuid));
    } catch (e) {
      if (!isPoisonPillFirestoreError(e)) {
        rethrow;
      }
      AppLogger.w(
        "$logContext: Batch of ${chunk.length} rejected ($e). Retrying items individually to isolate bad documents...",
      );
      for (final w in chunk) {
        if (shouldContinue != null && !shouldContinue()) break;
        try {
          await runSingle(w);
          succeeded.add(w.uuid);
        } catch (singleErr, st) {
          failed.add(w.uuid);
          lastError = singleErr;
          AppLogger.e(
            "$logContext: Skipping rejected document (uuid: ${w.uuid})",
            error: singleErr,
            stack: st,
          );
        }
      }
    }
  }

  return BatchPushResult(
    succeededUuids: succeeded,
    failedUuids: failed,
    lastError: lastError,
  );
}

/// Deletes remote tombstone documents older than [cutoff] in bounded batches.
Future<int> compactRemoteTombstones({
  required FirebaseFirestore db,
  required CollectionReference<Map<String, dynamic>> col,
  required DateTime cutoff,
  required String logContext,
  int limit = 200,
}) async {
  final snapshot = await col
      .where(FirestoreConstants.fieldIsHardDeleted, isEqualTo: true)
      .where(
        FirestoreConstants.fieldLastUpdatedAt,
        isLessThan: Timestamp.fromDate(cutoff),
      )
      .limit(limit)
      .get();

  if (snapshot.docs.isEmpty) return 0;

  final batch = db.batch();
  for (final doc in snapshot.docs) {
    batch.delete(doc.reference);
  }
  await batch.commit();
  AppLogger.d(
    "$logContext: Compacted ${snapshot.docs.length} expired tombstone(s) older than $cutoff.",
  );
  return snapshot.docs.length;
}
