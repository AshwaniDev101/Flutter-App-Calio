import 'package:calio/core/config/calorie_config.dart';
import 'package:calio/core/theme/app_theme.dart';
import 'package:calio/database/shared_preference/calorie_preferences.dart';
import 'package:calio/features/home/widgets/calorie_bar/calorie_bar_rounded.dart';
import 'package:calio/features/settings/view/calorie_configure_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestCalorieConfigNotifier extends CalorieConfigNotifier {
  CalorieConfig? lastSavedConfig;
  bool? lastApplyToAllHistory;
  int updateCallCount = 0;

  @override
  CalorieConfig build() => const CalorieConfig();

  @override
  Future<void> updateTargets({
    double? tick1,
    double? tick2,
    double? tick3,
    double? maxCalories,
    bool applyToAllHistory = false,
  }) async {
    updateCallCount++;
    lastApplyToAllHistory = applyToAllHistory;
    lastSavedConfig = CalorieConfig(
      tick1: tick1 ?? state.tick1,
      tick2: tick2 ?? state.tick2,
      tick3: tick3 ?? state.tick3,
      maxCalories: maxCalories ?? state.maxCalories,
      useRelativeTickSpacing: state.useRelativeTickSpacing,
    );
    state = lastSavedConfig!;
  }
}

Widget _buildTestApp({
  required _TestCalorieConfigNotifier notifier,
  SharedPreferences? prefs,
}) {
  return ProviderScope(
    overrides: [
      calorieConfigProvider.overrideWith(() => notifier),
      if (prefs != null) sharedPreferencesProvider.overrideWithValue(prefs),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: const CalorieConfigurePage(),
    ),
  );
}

void main() {
  testWidgets('renders calculator, CalorieSemicircleProgressBarWidget preview, and threshold sliders', (tester) async {
    tester.view.physicalSize = const Size(1100, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final notifier = _TestCalorieConfigNotifier();
    await tester.pumpWidget(_buildTestApp(notifier: notifier));
    await tester.pumpAndSettle();

    expect(find.text('Calorie Target Calculator'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.byType(CalorieSemicircleProgressBarWidget), findsOneWidget);
    expect(find.byKey(const ValueKey('goal_range_slider')), findsOneWidget);
    expect(find.byKey(const ValueKey('exceeded_slider')), findsOneWidget);
    expect(find.byKey(const ValueKey('max_scale_slider')), findsOneWidget);
    expect(find.byKey(const ValueKey('sample_intake_slider')), findsOneWidget);

    final switchTile = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switchTile.value, isTrue);

    final previewWidget = tester.widget<CalorieSemicircleProgressBarWidget>(
      find.byType(CalorieSemicircleProgressBarWidget),
    );
    expect(previewWidget.config?.tick1, 1782);
    expect(previewWidget.config?.tick2, 1982);
    expect(previewWidget.config?.tick3, 2382);
    expect(previewWidget.config?.maxCalories, 2900);
  });

  testWidgets('Use recommended thresholds starts enabled with target range and TDEE and locks manual edits', (tester) async {
    tester.view.physicalSize = const Size(1100, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final notifier = _TestCalorieConfigNotifier();
    await tester.pumpWidget(_buildTestApp(notifier: notifier));
    await tester.pumpAndSettle();

    // Default metrics: Male, 100kg, 180cm, 29y -> BMR=1985, TDEE=2382, deficit=500 -> range 1782..1982
    final previewWidget = tester.widget<CalorieSemicircleProgressBarWidget>(
      find.byType(CalorieSemicircleProgressBarWidget),
    );
    expect(previewWidget.config?.tick1, 1782);
    expect(previewWidget.config?.tick2, 1982);
    expect(previewWidget.config?.tick3, 2382);
    expect(previewWidget.config?.maxCalories, 2900);

    final lockedSlider = tester.widget<RangeSlider>(
      find.byKey(const ValueKey('goal_range_slider')),
    );
    expect(lockedSlider.onChanged, isNull);

    final toggle = find.text('Use recommended thresholds');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    final unlockedSlider = tester.widget<RangeSlider>(
      find.byKey(const ValueKey('goal_range_slider')),
    );
    expect(unlockedSlider.onChanged, isNotNull);
  });

  testWidgets('sliders update live preview and Defaults restores initial targets', (tester) async {
    tester.view.physicalSize = const Size(1100, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final notifier = _TestCalorieConfigNotifier();
    await tester.pumpWidget(_buildTestApp(notifier: notifier));
    await tester.pumpAndSettle();

    final toggle = find.text('Use recommended thresholds');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    final rangeSlider = tester.widget<RangeSlider>(
      find.byKey(const ValueKey('goal_range_slider')),
    );
    rangeSlider.onChanged?.call(const RangeValues(1350, 1850));
    await tester.pumpAndSettle();

    final exceededSlider = tester.widget<Slider>(
      find.byKey(const ValueKey('exceeded_slider')),
    );
    exceededSlider.onChanged?.call(2600);
    await tester.pumpAndSettle();

    final maxScaleSlider = tester.widget<Slider>(
      find.byKey(const ValueKey('max_scale_slider')),
    );
    maxScaleSlider.onChanged?.call(4000);
    await tester.pumpAndSettle();

    var previewWidget = tester.widget<CalorieSemicircleProgressBarWidget>(
      find.byType(CalorieSemicircleProgressBarWidget),
    );
    expect(previewWidget.config?.tick1, 1350);
    expect(previewWidget.config?.tick2, 1850);
    expect(previewWidget.config?.tick3, 2600);
    expect(previewWidget.config?.maxCalories, 4000);

    final defaultsBtn = find.text('Defaults');
    await tester.ensureVisible(defaultsBtn);
    await tester.tap(defaultsBtn);
    await tester.pumpAndSettle();

    previewWidget = tester.widget<CalorieSemicircleProgressBarWidget>(
      find.byType(CalorieSemicircleProgressBarWidget),
    );
    expect(previewWidget.config?.tick1, 1500);
    expect(previewWidget.config?.tick2, 1700);
    expect(previewWidget.config?.tick3, 2500);
    expect(previewWidget.config?.maxCalories, 3500);
  });

  testWidgets('validates invalid threshold ordering and saves valid updates with scope', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final notifier = _TestCalorieConfigNotifier();
    await tester.pumpWidget(_buildTestApp(notifier: notifier));
    await tester.pumpAndSettle();

    final defaultsBtn = find.text('Defaults');
    await tester.ensureVisible(defaultsBtn);
    await tester.tap(defaultsBtn);
    await tester.pumpAndSettle();

    final minField = find.byKey(const ValueKey('min_goal_field'));
    await tester.ensureVisible(minField);
    await tester.enterText(minField, '2000');
    await tester.pumpAndSettle();

    final updateBtn = find.text('Update');
    await tester.ensureVisible(updateBtn);
    await tester.tap(updateBtn);
    await tester.pumpAndSettle();

    expect(find.text('Must be < Max Goal'), findsOneWidget);
    expect(notifier.updateCallCount, 0);

    await tester.ensureVisible(minField);
    await tester.enterText(minField, '1450');
    await tester.pumpAndSettle();

    final allHistory = find.text('All history');
    await tester.ensureVisible(allHistory);
    await tester.tap(allHistory);
    await tester.pumpAndSettle();

    await tester.ensureVisible(updateBtn);
    await tester.tap(updateBtn);
    await tester.pumpAndSettle();

    expect(notifier.updateCallCount, 1);
    expect(notifier.lastApplyToAllHistory, isTrue);
    expect(notifier.lastSavedConfig?.tick1, 1450);
    expect(notifier.lastSavedConfig?.tick2, 1700);
    expect(notifier.lastSavedConfig?.tick3, 2500);
    expect(notifier.lastSavedConfig?.maxCalories, 3500);
  });

  testWidgets('persists calculator settings and recommended toggle in SharedPreferences', (tester) async {
    tester.view.physicalSize = const Size(1100, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final notifier = _TestCalorieConfigNotifier();

    await tester.pumpWidget(_buildTestApp(notifier: notifier, prefs: prefs));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Female (-161)'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mild (-250)'));
    await tester.pumpAndSettle();

    final toggle = find.text('Use recommended thresholds');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    var saved = CaloriePreferences(prefs).loadCalculatorSettings();
    expect(saved.isMale, isFalse);
    expect(saved.deficitKcal, 250);
    expect(saved.useRecommendedThresholds, isFalse);

    // Recreate page to simulate reopening from Settings
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _buildTestApp(notifier: _TestCalorieConfigNotifier(), prefs: prefs),
    );
    await tester.pumpAndSettle();

    var switchTile = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switchTile.value, isFalse);

    await tester.ensureVisible(find.text('Use recommended thresholds'));
    await tester.tap(find.text('Use recommended thresholds'));
    await tester.pumpAndSettle();

    saved = CaloriePreferences(prefs).loadCalculatorSettings();
    expect(saved.useRecommendedThresholds, isTrue);

    switchTile = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switchTile.value, isTrue);

    // Female, 100kg, 180cm, 29y -> BMR=1819, TDEE=2182.8, deficit=250 -> center=1932.8 -> range 1833..2033
    final previewWidget = tester.widget<CalorieSemicircleProgressBarWidget>(
      find.byType(CalorieSemicircleProgressBarWidget),
    );
    expect(previewWidget.config?.tick1, 1833);
    expect(previewWidget.config?.tick2, 2033);
  });

  testWidgets('Relative Tick Spacing toggle in preview updates config and persists', (tester) async {
    tester.view.physicalSize = const Size(1100, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final notifier = _TestCalorieConfigNotifier();

    await tester.pumpWidget(_buildTestApp(notifier: notifier, prefs: prefs));
    await tester.pumpAndSettle();

    var previewWidget = tester.widget<CalorieSemicircleProgressBarWidget>(
      find.byType(CalorieSemicircleProgressBarWidget),
    );
    expect(previewWidget.config?.useRelativeTickSpacing, isTrue);

    final spacingSwitch = find.byKey(
      const ValueKey('preview_relative_tick_spacing_switch'),
    );
    await tester.ensureVisible(spacingSwitch);
    await tester.tap(spacingSwitch);
    await tester.pumpAndSettle();

    previewWidget = tester.widget<CalorieSemicircleProgressBarWidget>(
      find.byType(CalorieSemicircleProgressBarWidget),
    );
    expect(previewWidget.config?.useRelativeTickSpacing, isFalse);
    expect(CaloriePreferences(prefs).relativeTickSpacing, isFalse);
  });
}
