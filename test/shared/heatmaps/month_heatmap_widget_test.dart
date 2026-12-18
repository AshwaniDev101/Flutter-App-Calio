import 'package:calio/core/models/food_stats.dart';
import 'package:calio/shared/heatmaps/month_calendar_heatmap.dart';
import 'package:calio/shared/heatmaps/mini_heatmap_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MonthHeatmapWidget opens MonthCalendarHeatmap popup with weekdays and forwards selected date', (tester) async {
    SharedPreferences.setMockInitialValues({});
    DateTime? selectedDate;
    final currentDate = DateTime(2026, 12, 16);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: MiniHeatmapWidget(
                currentDateTime: currentDate,
                heatmapData: const <String, FoodStats>{},
                onDateSelected: (date) => selectedDate = date,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(MonthCalendarHeatmap), findsNothing);

    await tester.tap(find.byType(MiniHeatmapWidget));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(MonthCalendarHeatmap), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(MonthCalendarHeatmap),
        matching: find.text('10'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(selectedDate, DateTime(2026, 11, 10));
  });
}
