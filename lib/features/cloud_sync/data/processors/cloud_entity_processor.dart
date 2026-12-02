import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class CloudEntityProcessor {
  final Ref ref;

  CloudEntityProcessor(this.ref);

  String get entityName;
  String get collectionName;
  int get dependencyLevel;

  Future<int> pushPendingChanges();
  Future<int> pullRemoteChanges(int lastSyncTime);
  Future<void> processIncomingCloudItem(Map<String, dynamic> data);
}
