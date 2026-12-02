import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SyncMode {
  offline,
  cloud;

  bool get isCloud => this == SyncMode.cloud;
  bool get isOffline => this == SyncMode.offline;
  bool get isSyncing => this != SyncMode.offline;
}

final syncModeProvider = NotifierProvider<SyncModeNotifier, SyncMode>(() {
  return SyncModeNotifier();
});

class SyncModeNotifier extends Notifier<SyncMode> {
  @override
  SyncMode build() {
    return SyncMode.cloud;
  }

  void setMode(SyncMode newMode) {
    state = newMode;
  }
}
