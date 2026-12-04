import 'package:flutter/material.dart';

import 'export_page.dart';
import 'import_page.dart';

class ImportExporterPage extends StatelessWidget {
  const ImportExporterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Backup & Restore'),
          centerTitle: true,
          bottom: TabBar(
            labelColor: theme.colorScheme.primary,
            unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
            indicatorColor: theme.colorScheme.primary,
            tabs: const [
              Tab(
                icon: Icon(Icons.download_rounded),
                text: 'Export',
              ),
              Tab(
                icon: Icon(Icons.upload_rounded),
                text: 'Import',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            ExportPage(),
            ImportPage(),
          ],
        ),
      ),
    );
  }
}
