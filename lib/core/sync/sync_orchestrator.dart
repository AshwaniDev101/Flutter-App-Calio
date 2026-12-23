import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/firebase/auth/firebase_provider.dart';
import '../../features/cloud_sync/data/cloud_sync_service.dart';
import '../utils/logger.dart';
import 'sync_engine.dart';
import 'sync_status.dart';

final syncOrchestratorProvider = Provider<SyncOrchestrator>((ref) {
  final orchestrator = SyncOrchestrator(ref);
  orchestrator.init();
  ref.onDispose(() => orchestrator.dispose());
  return orchestrator;
});

class SyncOrchestrator with WidgetsBindingObserver {
  final Ref ref;
  Timer? _debounceTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _accountSwitchPaused = false;
  bool _wasOffline = false;

  SyncOrchestrator(this.ref);

  /// Returns `true` when Firebase has been initialized in the current runtime.
  static bool get isRuntimeAvailable => Firebase.apps.isNotEmpty;

  /// Triggers a debounced sync if Firebase is initialized and the orchestrator
  /// is available (safe no-op in headless unit tests without `WidgetsBinding`).
  static void tryTriggerSync(
    Ref ref, {
    bool isUserInitiated = true,
    bool pullRemote = false,
  }) {
    if (!isRuntimeAvailable) return;
    try {
      ref.read(syncOrchestratorProvider).triggerSync(
            isUserInitiated: isUserInitiated,
            pullRemote: pullRemote,
          );
    } catch (e) {
      AppLogger.t('SyncOrchestrator: tryTriggerSync skipped: $e');
    }
  }

  void init() {
    WidgetsBinding.instance.addObserver(this);
    _listenToConnectivity();

    Future.microtask(() {
      _evaluateState();
    });

    ref.listen(syncModeProvider, (previous, next) {
      _evaluateState();
    });

    ref.listen(authStateProvider, (previous, next) {
      _evaluateState();
    });
  }

  void _listenToConnectivity() {
    try {
      final connectivity = Connectivity();
      unawaited(
        connectivity.checkConnectivity().then(
          _handleConnectivityResults,
          onError: (Object e) {
            AppLogger.t("SyncOrchestrator: Unable to check initial connectivity: $e");
          },
        ),
      );
      _connectivitySubscription = connectivity.onConnectivityChanged.listen(
        _handleConnectivityResults,
        onError: (Object e) {
          AppLogger.t("SyncOrchestrator: Connectivity stream error: $e");
        },
      );
    } catch (e) {
      AppLogger.t("SyncOrchestrator: Connectivity monitoring unavailable: $e");
    }
  }

  void _handleConnectivityResults(List<ConnectivityResult> results) {
    final isOffline = results.isEmpty ||
        results.every((result) => result == ConnectivityResult.none);
    final mode = ref.read(syncModeProvider);
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    final canSync = !_accountSwitchPaused && mode.isCloud && currentUser != null;

    if (isOffline) {
      _wasOffline = true;
      if (canSync) {
        ref.read(syncStatusProvider.notifier).setPhase(SyncPhase.offline);
      }
      return;
    }

    if (_wasOffline) {
      _wasOffline = false;
      if (canSync) {
        AppLogger.d("SyncOrchestrator: Connectivity restored. Resetting backoff and syncing...");
        ref.read(cloudSyncServiceProvider).resetBackoffAndSync(pullRemote: true);
      }
    }
  }

  /// Temporarily pauses automatic cloud sync startup while an interactive
  /// sign-in / account-switch confirmation dialog is in progress.
  void pauseForAccountSwitch() {
    _accountSwitchPaused = true;
    _debounceTimer?.cancel();
    ref.read(cloudSyncServiceProvider).stop();
  }

  /// Resumes cloud sync after account-switch handling finishes.
  void resumeAfterAccountSwitch({bool forceFullPull = false}) {
    _accountSwitchPaused = false;
    _evaluateState(forceFullPull: forceFullPull);
  }

  void _evaluateState({bool forceFullPull = false}) {
    if (_accountSwitchPaused) {
      AppLogger.d("SyncOrchestrator: Sync paused during account-switch flow.");
      return;
    }
    final mode = ref.read(syncModeProvider);
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    final cloudWorker = ref.read(cloudSyncServiceProvider);

    if (mode.isCloud && currentUser != null) {
      cloudWorker.start(forceFullPull: forceFullPull);
    } else {
      cloudWorker.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_accountSwitchPaused) return;
      final mode = ref.read(syncModeProvider);
      final currentUser = ref.read(firebaseAuthProvider).currentUser;
      if (mode.isCloud && currentUser != null) {
        AppLogger.d("SyncOrchestrator: App resumed. Triggering Cloud Sync...");
        ref.read(cloudSyncServiceProvider).executeFullSync(pullRemote: true);
      }
    }
  }

  void triggerSync({bool isUserInitiated = true, bool pullRemote = false}) {
    if (!isRuntimeAvailable || _accountSwitchPaused) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(Duration(milliseconds: isUserInitiated ? 300 : 500), () {
      _executeSync(isUserInitiated: isUserInitiated, pullRemote: pullRemote);
    });
  }

  void _executeSync({required bool isUserInitiated, required bool pullRemote}) {
    if (_accountSwitchPaused) return;
    final mode = ref.read(syncModeProvider);
    final currentUser = ref.read(firebaseAuthProvider).currentUser;

    if (mode.isCloud && currentUser != null) {
      AppLogger.d("SyncOrchestrator: Routing sync to Cloud Engine [isUserInitiated: $isUserInitiated, pullRemote: $pullRemote].");
      ref.read(cloudSyncServiceProvider).executeFullSync(pullRemote: pullRemote);
    } else {
      AppLogger.t("SyncOrchestrator: Sync requested, but app is in Offline mode or user is not signed in.");
    }
  }

  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    WidgetsBinding.instance.removeObserver(this);
  }
}
