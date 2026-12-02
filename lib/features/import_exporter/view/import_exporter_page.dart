import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../core/utils/logger.dart';

class ImportExporterPage extends StatelessWidget {
  ImportExporterPage({super.key});

  final textEditingController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import Exported')),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Center(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        removeLegacyTimestampField();
                      },
                      child: const Text('removeLegacyTimestampField'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  height: 300,
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.all(8),
                  child: TextField(
                    controller: textEditingController,
                    readOnly: true,
                    showCursor: false,
                    expands: true,
                    maxLines: null,
                    style: TextStyle(color: Colors.grey.shade600, fontFamily: 'monospace', fontSize: 8),
                    decoration: const InputDecoration(border: InputBorder.none, isCollapsed: true),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> fixMixedAlignment() async {
    final db = FirebaseFirestore.instance;
    final ref = db.collection('users').doc('user1').collection('history').doc('2025').collection('data');

    final snapshot = await ref.get();

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final id = doc.id;

      if (data.containsKey('createdAt') && data.containsKey('lastUpdatedAt')) {
        continue;
      }

      final Timestamp? oldTimestamp = data['timestamp'];
      if (oldTimestamp == null) {
        AppLogger.w('ImportExporterPage: ⚠️ Missing timestamp for doc $id');
        continue;
      }

      final DateTime idDateTime = DateTimeHelper.fromDayMonthId(id, 2025);

      await ref.doc(id).update({
        'createdAt': Timestamp.fromDate(idDateTime),
        'lastUpdatedAt': oldTimestamp,
      });

      AppLogger.d('ImportExporterPage: Migrated doc $id');
    }
  }

  Future<void> removeLegacyTimestampField() async {
    final db = FirebaseFirestore.instance;

    final ref = db
        .collection('users')
        .doc('user1')
        .collection('history')
        .doc('2025')
        .collection('data');

    final snapshot = await ref.get();

    for (final doc in snapshot.docs) {
      final data = doc.data();

      if (data.containsKey('timestamp')) {
        await ref.doc(doc.id).update({
          'timestamp': FieldValue.delete(),
        });

        AppLogger.d('ImportExporterPage: Removed legacy timestamp from ${doc.id}');
      }
    }

    AppLogger.i('ImportExporterPage: Legacy timestamp cleanup complete');
  }
}
