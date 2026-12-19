import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../core/config/user_settings.dart';
import '../../../core/helpers/timestamp_helper.dart';
import 'constants.dart';

class FirestoreUserSettingsService {
  FirestoreUserSettingsService._();

  static final instance = FirestoreUserSettingsService._();

  String? get userId => FirebaseAuth.instance.currentUser?.uid;

  FirebaseFirestore? get _db {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>>? get _settingsCollection {
    final uid = userId;
    final db = _db;
    if (db == null || uid == null) return null;
    return db
        .collection(FirestoreConstants.colUsers)
        .doc(uid)
        .collection(FirestoreConstants.colSettings);
  }

  DocumentReference<Map<String, dynamic>>? get _userSettingsDoc {
    return _settingsCollection?.doc(FirestoreConstants.docUserSettings);
  }

  Future<void> pushUserSettings(UserSettings settings) async {
    final doc = _userSettingsDoc;
    if (doc == null) return;

    final payload = settings.toJson(includeSyncState: false);
    payload['updatedAt'] = Timestamp.fromDate(settings.updatedAt.toUtc());
    payload[FirestoreConstants.fieldLastUpdatedAt] =
        FieldValue.serverTimestamp();

    await doc.set(payload, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> getRemoteUserSettings() async {
    final doc = _userSettingsDoc;
    if (doc == null) return null;

    final snapshot = await doc.get();
    if (!snapshot.exists) return null;
    return snapshot.data();
  }

  Stream<Map<String, dynamic>> watchRemoteChanges(int cursorMs) {
    final docRef = _userSettingsDoc;
    if (docRef == null) return const Stream.empty();

    return docRef.snapshots().asyncExpand((snapshot) async* {
      if (!snapshot.exists) return;
      final data = snapshot.data();
      if (data == null) return;

      if (cursorMs > 0) {
        final rawTs = data[FirestoreConstants.fieldLastUpdatedAt];
        final dt = TimestampHelper.parseToDateTime(rawTs);
        if (dt != null && dt.millisecondsSinceEpoch < cursorMs) {
          return;
        }
      }

      yield Map<String, dynamic>.from(data);
    });
  }
}
