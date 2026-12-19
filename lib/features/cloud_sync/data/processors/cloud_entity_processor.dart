import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef PullResult = ({int pulledCount, int? maxServerTimestampMs});

typedef PushResult = ({int pushedCount, int failedCount, Object? lastError});

abstract class CloudEntityProcessor {
  final Ref ref;

  CloudEntityProcessor(this.ref);

  String get entityName;
  String get collectionName;
  int get dependencyLevel;

  Future<PushResult> pushPendingChanges();
  Future<PullResult> pullRemoteChanges(int lastSyncTime);
  Future<void> processIncomingCloudItem(Map<String, dynamic> data);
}
