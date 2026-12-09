import 'package:calio/core/config/calorie_config.dart';
import 'package:calio/core/theme/app_theme.dart';
import 'package:calio/database/shared_preference/calorie_preferences.dart';
import 'package:calio/features/home/widgets/calorie_bar/calorie_bar_linear.dart';
import 'package:calio/features/home/widgets/calorie_bar/calorie_bar_rounded.dart';
import 'package:calio/features/home/widgets/lifestyle_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CalorieConfig tick spacing', () {
    test('defaults to relative tick spacing with proportional segments and numToFrac', () {
      const config = CalorieConfig(
        tick1: 1500,
        tick2: 1700,
        tick3: 2500,
        maxCalories: 3500,
      );

      expect(config.useRelativeTickSpacing, isTrue);

      final seg = config.segments();
      expect(seg.tick1Frac, closeTo(1500 / 3500, 1e-6));
      expect(seg.tick2Frac, closeTo(1700 / 3500, 1e-6));
      expect(seg.tick3Frac, closeTo(2500 / 3500, 1e-6));
      expect(seg.segFrac0, closeTo(1500 / 3500, 1e-6));
      expect(seg.segFrac1, closeTo(200 / 3500, 1e-6));
      expect(seg.segFrac2, closeTo(800 / 3500, 1e-6));
      expect(seg.segFrac3, closeTo(1000 / 3500, 1e-6));

      expect(config.numToFrac(0), 0.0);
      expect(config.numToFrac(1500), closeTo(1500 / 3500, 1e-6));
      expect(config.numToFrac(1700), closeTo(1700 / 3500, 1e-6));
      expect(config.numToFrac(2500), closeTo(2500 / 3500, 1e-6));
      expect(config.numToFrac(3500), 1.0);
    });

    test('uses equal intervals when relative tick spacing is disabled', () {
      const config = CalorieConfig(
        tick1: 1500,
        tick2: 1700,
        tick3: 2500,
        maxCalories: 3500,
        useRelativeTickSpacing: false,
      );

      final seg = config.segments();
      expect(seg.tick1Frac, closeTo(0.25, 1e-6));
      expect(seg.tick2Frac, closeTo(0.50, 1e-6));
      expect(seg.tick3Frac, closeTo(0.75, 1e-6));
      expect(seg.segFrac0, closeTo(0.25, 1e-6));
      expect(seg.segFrac1, closeTo(0.25, 1e-6));
      expect(seg.segFrac2, closeTo(0.25, 1e-6));
      expect(seg.segFrac3, closeTo(0.25, 1e-6));

      expect(config.numToFrac(1500), closeTo(0.25, 1e-6));
      expect(config.numToFrac(1600), closeTo(0.375, 1e-6));
      expect(config.numToFrac(1700), closeTo(0.50, 1e-6));
      expect(config.numToFrac(2500), closeTo(0.75, 1e-6));
      expect(config.numToFrac(3500), 1.0);
    });

    test('nextThresholdInfo computes remaining kcal and next threshold color across zones', () {
      const config = CalorieConfig(
        tick1: 1500,
        tick2: 1700,
        tick3: 2500,
        maxCalories: 3500,
      );

      final under = config.nextThresholdInfo(1200);
      expect(under.nextThreshold, 1500);
      expect(under.remaining, 300);
      expect(under.nextColor, config.color1);

      final atTick1 = config.nextThresholdInfo(1500);
      expect(atTick1.nextThreshold, 1700);
      expect(atTick1.remaining, 200);
      expect(atTick1.nextColor, config.color2);

      final atTick2 = config.nextThresholdInfo(1700);
      expect(atTick2.nextThreshold, 2500);
      expect(atTick2.remaining, 800);
      expect(atTick2.nextColor, config.color3);

      final atTick3 = config.nextThresholdInfo(2500);
      expect(atTick3.nextThreshold, 3500);
      expect(atTick3.remaining, 1000);
      expect(atTick3.nextColor, config.color3);

      final overMax = config.nextThresholdInfo(3800);
      expect(overMax.nextThreshold, 3500);
      expect(overMax.remaining, 0);
      expect(overMax.nextColor, config.color3);
    });
  });

  group('CaloriePreferences & Providers', () {
    test('defaults relativeTickSpacing to true and persists updates', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final calPrefs = CaloriePreferences(prefs);

      expect(calPrefs.relativeTickSpacing, isTrue);
      expect(calPrefs.loadInto(const CalorieConfig()).useRelativeTickSpacing, isTrue);

      await calPrefs.setRelativeTickSpacing(false);
      expect(calPrefs.relativeTickSpacing, isFalse);
      expect(calPrefs.loadInto(const CalorieConfig()).useRelativeTickSpacing, isFalse);
    });

    test('relativeTickSpacingProvider updates timeline and active calorieConfigProvider', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(relativeTickSpacingProvider), isTrue);
      expect(container.read(calorieConfigProvider).useRelativeTickSpacing, isTrue);
      expect(
        container.read(calorieConfigForDateKeyProvider('2025-01-01')).useRelativeTickSpacing,
        isTrue,
      );

      await container.read(relativeTickSpacingProvider.notifier).setRelativeTickSpacing(false);

      expect(container.read(relativeTickSpacingProvider), isFalse);
      expect(container.read(calorieConfigProvider).useRelativeTickSpacing, isFalse);
      expect(
        container.read(calorieConfigForDateKeyProvider('2025-01-01')).useRelativeTickSpacing,
        isFalse,
      );
      expect(CaloriePreferences(prefs).relativeTickSpacing, isFalse);
    });

    test('lifestyleLabelProvider reads activityIndex from SharedPreferences and updates', () async {
      SharedPreferences.setMockInitialValues({'calc_activity_idx': 2});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(lifestyleActivityIndexProvider), 2);
      expect(container.read(lifestyleLabelProvider), 'Moderately Active');

      container.read(lifestyleActivityIndexProvider.notifier).setActivityIndex(4);
      expect(container.read(lifestyleLabelProvider), 'Extra Active');

      container.read(lifestyleActivityIndexProvider.notifier).setActivityIndex(99);
      expect(container.read(lifestyleLabelProvider), 'Extra Active');
    });
  });

  group('Calorie bar widgets', () {
    testWidgets('linear and rounded bars render and toggle spacing cleanly even at 0 kcal and tight thresholds', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      const tightConfig = CalorieConfig(
        tick1: 1500,
        tick2: 1550,
        tick3: 2500,
        maxCalories: 3500,
        animationDuration: Duration.zero,
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  final useRelative = ref.watch(relativeTickSpacingProvider);
                  final cfg = tightConfig.copyWith(useRelativeTickSpacing: useRelative);
                  return Column(
                    children: [
                      CalorieLinearProgressBarWidget(current: 0, config: cfg),
                      CalorieSemicircleProgressBarWidget(current: 1525, config: cfg),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CalorieLinearProgressBarWidget), findsOneWidget);
      expect(find.byType(CalorieSemicircleProgressBarWidget), findsOneWidget);

      await container.read(relativeTickSpacingProvider.notifier).setRelativeTickSpacing(false);
      await tester.pumpAndSettle();

      expect(container.read(relativeTickSpacingProvider), isFalse);
    });

    testWidgets('LifestyleBadge highlights lifestyle type in primary color with smaller prefix', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(
              child: LifestyleBadge(lifestyleLabel: 'Moderately Active'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final prefix = tester.widget<Text>(find.text('Lifestyle'));
      final value = tester.widget<Text>(find.text('Moderately Active'));

      expect(prefix.style?.fontSize, lessThan(value.style!.fontSize!));
      expect(value.style?.color, AppTheme.darkTheme.colorScheme.primary);
      expect(value.style?.fontWeight, FontWeight.w700);
    });
  });
}
