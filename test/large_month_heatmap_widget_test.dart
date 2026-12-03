import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calio/shared/widgets/large_month_heatmap_widget.dart';
import 'package:calio/features/home/models/food_stats.dart';

void main() {
  testWidgets('LargeMonthHeatmapWidget renders header, weekdays, cells, and legend', (WidgetTester tester) async {
    final testDate = DateTime(2024, 10, 15);
    final heatmapData = <String, FoodStats>{
      '2024-10-15': const FoodStats(calories: 1850.0),
      '2024-10-16': const FoodStats(calories: 2600.0),
    };

    DateTime? selectedDate;
    DateTime? monthChangedDate;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LargeMonthHeatmapWidget(
              currentDateTime: testDate,
              heatmapData: heatmapData,
              onDateSelected: (date) => selectedDate = date,
              onMonthChanged: (month) => monthChangedDate = month,
            ),
          ),
        ),
      ),
    );

    // Verify Month & Year header is rendered
    expect(find.text('October 2024'), findsOneWidget);

    // Verify Weekday headers are rendered (Monday-start default)
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);
    expect(find.text('Wed'), findsOneWidget);
    expect(find.text('Thu'), findsOneWidget);
    expect(find.text('Fri'), findsOneWidget);
    expect(find.text('Sat'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);

    // Verify Legend title and items are rendered
    expect(find.text('Legend:'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('≤1.5k'), findsOneWidget);
    expect(find.text('1.5-1.7k'), findsOneWidget);
    expect(find.text('1.7-2.5k'), findsOneWidget);
    expect(find.text('>2.5k'), findsOneWidget);

    // Verify calorie text for oct 15 is formatted and displayed
    expect(find.text('1,850 kcal'), findsOneWidget);
    expect(find.text('2,600 kcal'), findsOneWidget);

    // Tap next month button
    final nextMonthButton = find.byIcon(Icons.chevron_right_rounded);
    expect(nextMonthButton, findsOneWidget);
    await tester.tap(nextMonthButton);
    await tester.pumpAndSettle();

    expect(find.text('November 2024'), findsOneWidget);
    expect(monthChangedDate, isNotNull);
    expect(monthChangedDate?.month, 11);

    // Tap previous month button
    final prevMonthButton = find.byIcon(Icons.chevron_left_rounded);
    expect(prevMonthButton, findsOneWidget);
    await tester.tap(prevMonthButton);
    await tester.pumpAndSettle();

    expect(find.text('October 2024'), findsOneWidget);

    // Tap a day cell
    await tester.tap(find.text('1,850 kcal'));
    await tester.pumpAndSettle();
    expect(selectedDate, isNotNull);
    expect(selectedDate?.day, 15);
  });
}
