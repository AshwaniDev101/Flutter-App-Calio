import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/firebase/auth/firebase_provider.dart';
import '../../features/cloud_sync/data/cloud_sync_service.dart';
import '../utils/logger.dart';
import 'sync_engine.dart';

final syncOrchestratorProvider = Provider<SyncOrchestrator>((ref) {
  final orchestrator = SyncOrchestrator(ref);
  orchestrator.init();
  ref.onDispose(() => orchestrator.dispose());
  return orchestrator;
});

class SyncOrchestrator with WidgetsBindingObserver {
  final Ref ref;
  Timer? _debounceTimer;

  SyncOrchestrator(this.ref);

  void init() {
    WidgetsBinding.instance.addObserver(this);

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

  void _evaluateState() {
    final mode = ref.read(syncModeProvider);
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    final cloudWorker = ref.read(cloudSyncServiceProvider);

    if (mode.isCloud && currentUser != null) {
      cloudWorker.start();
    } else {
      cloudWorker.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final mode = ref.read(syncModeProvider);
      final currentUser = ref.read(firebaseAuthProvider).currentUser;
      if (mode.isCloud && currentUser != null) {
        AppLogger.d("SyncOrchestrator: App resumed. Triggering Cloud Sync...");
        ref.read(cloudSyncServiceProvider).executeFullSync();
      }
    }
  }

  void triggerSync({bool isUserInitiated = true}) {
    if (isUserInitiated) {
      _debounceTimer?.cancel();
      _debounceTimer = null;
      _executeSync(isUserInitiated: true);
    } else {
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        _executeSync(isUserInitiated: false);
      });
    }
  }

  void _executeSync({required bool isUserInitiated}) {
    final mode = ref.read(syncModeProvider);
    final currentUser = ref.read(firebaseAuthProvider).currentUser;

    if (mode.isCloud && currentUser != null) {
      AppLogger.d("SyncOrchestrator: Routing sync to Cloud Engine [isUserInitiated: $isUserInitiated].");
      ref.read(cloudSyncServiceProvider).executeFullSync();
    } else {
      AppLogger.t("SyncOrchestrator: Sync requested, but app is in Offline mode or user is not signed in.");
    }
  }

  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    WidgetsBinding.instance.removeObserver(this);
  }
}
