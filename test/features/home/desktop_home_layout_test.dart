import 'dart:async';

import 'package:calio/core/models/food_stats.dart';
import 'package:calio/features/home/view/layouts/desktop_home_layout.dart';
import 'package:calio/features/home/viewmodel/food_manager.dart';
import 'package:calio/features/home/viewmodel/home_view_model.dart';
import 'package:calio/features/user_history/viewmodel/user_history_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart' as provider;
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHistoryViewModel extends ChangeNotifier implements CalorieHistoryViewModel {
  @override
  DateTime get pageDateTime => DateTime(2026, 12, 11);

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
          pageDateTime: DateTime(2026, 12, 11),
          isOldPage: false,
        );

  @override
  Stream<List<FoodItemDisplay>> get watchMergedFoodList => foodListStream;

  @override
  Stream<FoodStats?> get watchCurrentDayDashboardFoodStats => statsStream;
}

FoodItemDisplay _food(String id, String name, double calories) {
  return FoodItemDisplay(
    id: id,
    name: name,
    calories: calories,
    measurementValue: 100,
    measurementType: 'g',
    price: 0,
    currency: '₹',
    count: 0,
  );
}

void main() {
  testWidgets('DesktopHomeLayout shows Food List item count as Food List (N)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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

    await tester.pumpWidget(
      ProviderScope(
        child: provider.ChangeNotifierProvider<CalorieHistoryViewModel>.value(
          value: fakeHistoryVm,
          child: MaterialApp(
            home: Scaffold(
              body: SafeArea(
                child: DesktopHomeLayout(
                  vm: fakeVm,
                  heatmapData: const {},
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Before first stream emission, falls back cleanly to 'Food List'.
    expect(find.text('Food List'), findsOneWidget);

    // Empty list emits 0.
    foodController.add(const []);
    await tester.pump();
    await tester.pump();
    expect(find.text('Food List (0)'), findsOneWidget);

    // Emitting items updates count to N.
    foodController.add([
      _food('1', 'Oats', 150),
      _food('2', 'Banana', 90),
      _food('3', 'Milk', 120),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('Food List (3)'), findsOneWidget);
  });
}
