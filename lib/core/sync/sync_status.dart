import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SyncPhase {
  disabled,
  offline,
  idle,
  syncing,
  error,
}

class SyncStatusState {
  final SyncPhase phase;
  final int pendingCount;
  final int failedItemCount;
  final DateTime? lastSyncedAt;
  final String? lastError;

  const SyncStatusState({
    this.phase = SyncPhase.disabled,
    this.pendingCount = 0,
    this.failedItemCount = 0,
    this.lastSyncedAt,
    this.lastError,
  });

  bool get hasAttentionNeeded =>
      phase == SyncPhase.error ||
      phase == SyncPhase.offline ||
      pendingCount > 0 ||
      failedItemCount > 0;

  SyncStatusState copyWith({
    SyncPhase? phase,
    int? pendingCount,
    int? failedItemCount,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return SyncStatusState(
      phase: phase ?? this.phase,
      pendingCount: pendingCount ?? this.pendingCount,
      failedItemCount: failedItemCount ?? this.failedItemCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncStatusState>(
  SyncStatusNotifier.new,
);

class SyncStatusNotifier extends Notifier<SyncStatusState> {
  @override
  SyncStatusState build() => const SyncStatusState();

  void update(SyncStatusState next) {
    state = next;
  }

  void setPhase(SyncPhase phase, {String? error, bool clearError = false}) {
    state = state.copyWith(
      phase: phase,
      lastError: error,
      clearError: clearError,
    );
  }

  void setPendingCount(int count) {
    if (state.pendingCount == count) return;
    state = state.copyWith(pendingCount: count);
  }

  void markSyncSuccess({
    required DateTime syncedAt,
    required int pendingCount,
    required int failedItemCount,
    String? partialError,
  }) {
    state = SyncStatusState(
      phase: failedItemCount > 0 ? SyncPhase.error : SyncPhase.idle,
      pendingCount: pendingCount,
      failedItemCount: failedItemCount,
      lastSyncedAt: syncedAt,
      lastError: failedItemCount > 0
          ? (partialError ?? '$failedItemCount item(s) could not be synced')
          : null,
    );
  }

  void markSyncFailure({
    required String error,
    required int pendingCount,
    bool isOffline = false,
  }) {
    state = state.copyWith(
      phase: isOffline ? SyncPhase.offline : SyncPhase.error,
      pendingCount: pendingCount,
      lastError: error,
    );
  }

  void hydrateLastSyncedAt(DateTime? lastSyncedAt) {
    if (lastSyncedAt == null || state.lastSyncedAt == lastSyncedAt) return;
    state = state.copyWith(lastSyncedAt: lastSyncedAt);
  }
}
