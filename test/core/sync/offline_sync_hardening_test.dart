import 'package:calio/core/sync/sync_status.dart';
import 'package:calio/database/services/firebase/batch_push_helper.dart';
import 'package:calio/features/cloud_sync/data/cloud_sync_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// ignore: subtype_of_sealed_class
class _FakeDocRef implements DocumentReference<Map<String, dynamic>> {
  @override
  final String id;

  _FakeDocRef(this.id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

FirestoreBatchWrite _write(String id) => (
      uuid: id,
      docRef: _FakeDocRef(id),
      data: {'name': 'Item $id'},
    );

void main() {
  group('commitWithPoisonPillFallback', () {
    test('commits batch in one call on success', () async {
      var batchCalls = 0;
      var singleCalls = 0;

      final result = await commitWithPoisonPillFallback(
        writes: [_write('a'), _write('b'), _write('c')],
        logContext: 'Test',
        commitBatch: (chunk) async {
          batchCalls++;
          expect(chunk, hasLength(3));
        },
        commitSingle: (_) async {
          singleCalls++;
        },
      );

      expect(batchCalls, 1);
      expect(singleCalls, 0);
      expect(result.succeededUuids, ['a', 'b', 'c']);
      expect(result.failedUuids, isEmpty);
      expect(result.lastError, isNull);
    });

    test('isolates poison-pill doc on invalid-argument error while saving valid docs', () async {
      var singleCalls = 0;

      final result = await commitWithPoisonPillFallback(
        writes: [_write('ok-1'), _write('bad'), _write('ok-2')],
        logContext: 'Test',
        commitBatch: (_) async {
          throw FirebaseException(plugin: 'cloud_firestore', code: 'invalid-argument');
        },
        commitSingle: (w) async {
          singleCalls++;
          if (w.uuid == 'bad') {
            throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
          }
        },
      );

      expect(singleCalls, 3);
      expect(result.succeededUuids, ['ok-1', 'ok-2']);
      expect(result.failedUuids, ['bad']);
      expect(result.lastError, isA<FirebaseException>());
    });

    test('rethrows transient errors without falling back to single writes', () async {
      var singleCalls = 0;

      await expectLater(
        () => commitWithPoisonPillFallback(
          writes: [_write('a'), _write('b')],
          logContext: 'Test',
          commitBatch: (_) async {
            throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
          },
          commitSingle: (_) async {
            singleCalls++;
          },
        ),
        throwsA(isA<FirebaseException>()),
      );
      expect(singleCalls, 0);
    });
  });

  group('CloudSyncService backoff schedule', () {
    test('increases exponentially and caps at 5 minutes', () {
      expect(CloudSyncService.backoffDelayForAttempt(0), const Duration(seconds: 5));
      expect(CloudSyncService.backoffDelayForAttempt(1), const Duration(seconds: 15));
      expect(CloudSyncService.backoffDelayForAttempt(2), const Duration(seconds: 45));
      expect(CloudSyncService.backoffDelayForAttempt(3), const Duration(minutes: 2));
      expect(CloudSyncService.backoffDelayForAttempt(4), const Duration(minutes: 5));
      expect(CloudSyncService.backoffDelayForAttempt(10), const Duration(minutes: 5));
    });
  });

  group('SyncStatusNotifier', () {
    test('transitions through syncing, partial error, idle, and failure states', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(syncStatusProvider.notifier);
      expect(container.read(syncStatusProvider).phase, SyncPhase.disabled);

      final t1 = DateTime.utc(2026, 12, 1, 10, 0);
      notifier.hydrateLastSyncedAt(t1);
      expect(container.read(syncStatusProvider).lastSyncedAt, t1);

      notifier.markSyncSuccess(
        syncedAt: t1,
        pendingCount: 1,
        failedItemCount: 1,
      );
      var state = container.read(syncStatusProvider);
      expect(state.phase, SyncPhase.error);
      expect(state.failedItemCount, 1);
      expect(state.hasAttentionNeeded, isTrue);

      final t2 = DateTime.utc(2026, 12, 1, 10, 5);
      notifier.markSyncSuccess(
        syncedAt: t2,
        pendingCount: 0,
        failedItemCount: 0,
      );
      state = container.read(syncStatusProvider);
      expect(state.phase, SyncPhase.idle);
      expect(state.lastSyncedAt, t2);
      expect(state.lastError, isNull);
      expect(state.hasAttentionNeeded, isFalse);

      notifier.markSyncFailure(
        error: 'Network lost',
        pendingCount: 3,
        isOffline: true,
      );
      state = container.read(syncStatusProvider);
      expect(state.phase, SyncPhase.offline);
      expect(state.pendingCount, 3);
      expect(state.hasAttentionNeeded, isTrue);
    });
  });
}
