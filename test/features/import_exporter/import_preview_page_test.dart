import 'package:calio/features/import_exporter/data/backup_utils.dart';
import 'package:calio/features/import_exporter/view/import_preview_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BackupPreviewResult buildPreview(List<BackupPreviewItem> items) {
    return BackupPreviewResult(
      globalFoodsCount: items.length,
      historyCount: 0,
      items: items,
      rawGlobalFoodMaps: items.map((e) => e.rawMap).toList(),
      rawHistoryMaps: const [],
    );
  }

  BackupPreviewItem buildFoodItem(String id, String name) {
    return BackupPreviewItem(
      id: id,
      kind: BackupItemKind.food,
      sourceIndex: 0,
      rawMap: {'name': name, 'calories': 100},
      title: name,
      subtitle: '100 kcal',
      uuid: id,
      normalizedName: name.toLowerCase(),
      calories: 100,
    );
  }

  Widget wrap(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: child,
      ),
    );
  }

  testWidgets('remove item snackbar auto-dismisses even with Undo action', (
    tester,
  ) async {
    final preview = buildPreview([
      buildFoodItem('food-1', 'Apple'),
      buildFoodItem('food-2', 'Banana'),
    ]);

    await tester.pumpWidget(
      wrap(
        ImportPreviewPage(
          fileName: 'backup.json',
          previewResult: preview,
          existingLookup: ExistingBackupLookup.empty,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Remove from import').first);
    await tester.pumpAndSettle();

    expect(find.text('Removed "Apple" from import.'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Removed "Apple" from import.'), findsNothing);
  });

  testWidgets('rapid removals clear previous snackbar instead of queuing', (
    tester,
  ) async {
    final preview = buildPreview([
      buildFoodItem('food-1', 'Apple'),
      buildFoodItem('food-2', 'Banana'),
    ]);

    await tester.pumpWidget(
      wrap(
        ImportPreviewPage(
          fileName: 'backup.json',
          previewResult: preview,
          existingLookup: ExistingBackupLookup.empty,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Remove from import').first);
    await tester.pump();
    await tester.tap(find.byTooltip('Remove from import').first);
    await tester.pumpAndSettle();

    expect(find.text('Removed "Banana" from import.'), findsOneWidget);
    expect(find.text('Removed "Apple" from import.'), findsNothing);
  });

  testWidgets('expanding import options does not throw ListTile assertion', (
    tester,
  ) async {
    final preview = buildPreview([buildFoodItem('food-1', 'Apple')]);

    await tester.pumpWidget(
      wrap(
        ImportPreviewPage(
          fileName: 'backup.json',
          previewResult: preview,
          existingLookup: ExistingBackupLookup.empty,
        ),
      ),
    );

    await tester.tap(find.text('Import options'));
    await tester.pumpAndSettle();

    expect(find.byType(CheckboxListTile), findsNWidgets(2));
    expect(
      find.textContaining('Sync timestamps are always refreshed on restore.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Import as new copies (Duplicate)'));
    await tester.tap(find.text('Fresh timestamp (move dates to today)'));
    await tester.pumpAndSettle();

    expect(find.text('Duplicates • Fresh dates'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
