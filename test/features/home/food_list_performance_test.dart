import 'dart:async';

import 'package:calio/core/models/food_stats.dart';
import 'package:calio/features/home/viewmodel/food_manager.dart';
import 'package:calio/features/home/viewmodel/home_view_model.dart';
import 'package:calio/features/home/widgets/food_list/food_list_sliver.dart';
import 'package:calio/features/home/widgets/food_list/food_quantity_selector.dart';
import 'package:calio/features/home/widgets/header/top_progress_sliver.dart';
import 'package:calio/features/user_history/viewmodel/user_history_view_model.dart';
import 'package:calio/shared/menus/edit_delete_option_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHistoryViewModel extends ChangeNotifier implements CalorieHistoryViewModel {
  @override
  DateTime get pageDateTime => DateTime(2026, 12, 12);

  @override
  Map<String, FoodStats> get heatmap => const {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHomeViewModel extends CalorieCounterViewModel {
  final Stream<List<FoodItemDisplay>> foodListStream;
  final Stream<FoodStats?> statsStream;

  _FakeHomeViewModel({
    required this.foodListStream,
    required this.statsStream,
  }) : super(
          pageDateTime: DateTime(2026, 12, 12),
          isOldPage: false,
        );

  @override
  Stream<List<FoodItemDisplay>> get watchMergedFoodList => foodListStream;

  @override
  Stream<FoodStats?> get watchCurrentDayDashboardFoodStats => statsStream;
}

FoodItemDisplay _food(String id, String name, double calories, {String description = ''}) {
  return FoodItemDisplay(
    id: id,
    name: name,
    description: description,
    calories: calories,
    measurementValue: 100,
    measurementType: 'g',
    price: 0,
    currency: '₹',
    count: 0,
  );
}

void main() {
  testWidgets('FoodQuantitySelector renders without TextField and steps quantity', (tester) async {
    double? lastOld;
    double? lastNew;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FoodQuantitySelector(
            initialValue: 2,
            onChanged: (oldVal, newVal) {
              lastOld = oldVal;
              lastNew = newVal;
            },
          ),
        ),
      ),
    );

    expect(find.byType(TextField), findsNothing);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(lastOld, 2);
    expect(lastNew, 3);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(lastOld, 3);
    expect(lastNew, 2);
    expect(find.text('2'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('EditDeleteOptionMenuWidget opens menu and triggers callbacks', (tester) async {
    var edited = false;
    var deleted = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: EditDeleteOptionMenuWidget(
              onEdit: () => edited = true,
              onDelete: () => deleted = true,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(edited, isTrue);

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
  });

  testWidgets('FoodListSliver filters, sorts, and scrolls smoothly with TopProgressSliver', (tester) async {
    SharedPreferences.setMockInitialValues({});

    final foodController = StreamController<List<FoodItemDisplay>>.broadcast();
    final statsController = StreamController<FoodStats?>.broadcast();
    addTearDown(() async {
      await foodController.close();
      await statsController.close();
    });

    final fakeVm = _FakeHomeViewModel(
      foodListStream: foodController.stream,
      statsStream: statsController.stream,
    );
    final fakeHistoryVm = _FakeHistoryViewModel();

    final items = List.generate(
      40,
      (i) => _food('id_$i', 'Food Item ${i.toString().padLeft(2, '0')}', 100.0 + i, description: 'Line1\nLine2'),
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                TopProgressSliver(viewModel: fakeVm),
                FoodListSliver(
                  viewModel: fakeVm,
                  historyViewModel: fakeHistoryVm,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    foodController.add(items);
    statsController.add(const FoodStats(calories: 850));
    await tester.pumpAndSettle();

    expect(find.textContaining('Food Item 00'), findsOneWidget);
    expect(find.text('Line1 Line2'), findsWidgets);

    // Scroll down past TopProgressSliver collapse and back up.
    await tester.fling(find.byType(CustomScrollView), const Offset(0, -1200), 2000);
    await tester.pumpAndSettle();
    expect(find.textContaining('Food Item 00'), findsNothing);

    await tester.fling(find.byType(CustomScrollView), const Offset(0, 1200), 2000);
    await tester.pumpAndSettle();
    expect(find.textContaining('Food Item 00'), findsOneWidget);

    // Filtering via ViewModel updates FoodListSliver via its ListenableBuilder.
    fakeVm.updateSearchQuery = 'Item 25';
    await tester.pump();
    expect(find.textContaining('Food Item 25'), findsOneWidget);
    expect(find.textContaining('Food Item 00'), findsNothing);
  });
}
