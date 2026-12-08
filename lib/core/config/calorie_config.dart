import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/progress_visuals_helper.dart';
import '../theme/app_theme.dart';
import '../theme/calorie_bar_colors.dart';

class SegmentBreakdown {
  final double segFrac0;
  final double segFrac1;
  final double segFrac2;
  final double segFrac3;

  final double tick1Frac;
  final double tick2Frac;
  final double tick3Frac;

  const SegmentBreakdown({
    required this.segFrac0,
    required this.segFrac1,
    required this.segFrac2,
    required this.segFrac3,
    required this.tick1Frac,
    required this.tick2Frac,
    required this.tick3Frac,
  });
}

@immutable
class CalorieConfig {
  final double tick1;
  final double tick2;
  final double tick3;
  final double maxCalories;

  final double targetWeight0;
  final double targetWeight1;
  final double targetWeight2;
  final double targetWeight3;

  static const Color defaultColor0 = Color(0xFF504D4D);
  static const Color defaultColor1 = Color(0xFF6BCF9D);
  static const Color defaultColor2 = Color(0xFFFFD166);
  static const Color defaultColor3 = Color(0xFFFF6B6B);
  static const Color defaultBgColor = Color(0xFFECEFF1);

  final Color color0;
  final Color color1;
  final Color color2;
  final Color color3;
  final Color bgColor;

  final double strokeWidth;
  final Duration animationDuration;

  const CalorieConfig({
    this.tick1 = 1500,
    this.tick2 = 1700,
    this.tick3 = 2500,
    this.maxCalories = 3500,
    this.targetWeight0 = 1.0,
    this.targetWeight1 = 1.0,
    this.targetWeight2 = 1.0,
    this.targetWeight3 = 1.0,
    this.color0 = defaultColor0,
    this.color1 = defaultColor1,
    this.color2 = defaultColor2,
    this.color3 = defaultColor3,
    this.bgColor = defaultBgColor,
    this.strokeWidth = 22.0,
    this.animationDuration = const Duration(milliseconds: 600),
  });

  /// Semantic threshold aliases replacing legacy AppSettings constants.
  double get minCalories => tick1;
  double get idealCalories => tick2;
  double get maxTargetCalories => tick3;

  CalorieConfig copyWith({
    double? tick1,
    double? tick2,
    double? tick3,
    double? maxCalories,
    double? targetWeight0,
    double? targetWeight1,
    double? targetWeight2,
    double? targetWeight3,
    Color? color0,
    Color? color1,
    Color? color2,
    Color? color3,
    Color? bgColor,
    double? strokeWidth,
    Duration? animationDuration,
  }) {
    return CalorieConfig(
      tick1: tick1 ?? this.tick1,
      tick2: tick2 ?? this.tick2,
      tick3: tick3 ?? this.tick3,
      maxCalories: maxCalories ?? this.maxCalories,
      targetWeight0: targetWeight0 ?? this.targetWeight0,
      targetWeight1: targetWeight1 ?? this.targetWeight1,
      targetWeight2: targetWeight2 ?? this.targetWeight2,
      targetWeight3: targetWeight3 ?? this.targetWeight3,
      color0: color0 ?? this.color0,
      color1: color1 ?? this.color1,
      color2: color2 ?? this.color2,
      color3: color3 ?? this.color3,
      bgColor: bgColor ?? this.bgColor,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      animationDuration: animationDuration ?? this.animationDuration,
    );
  }

  /// Creates a copy of [CalorieConfig] with the given [CalorieBarColors]
  /// applied wherever default colors are still used.
  CalorieConfig withColors(CalorieBarColors themeColors) {
    return copyWith(
      color0: color0 == defaultColor0 ? themeColors.under : color0,
      color1: color1 == defaultColor1 ? themeColors.success : color1,
      color2: color2 == defaultColor2 ? themeColors.warning : color2,
      color3: color3 == defaultColor3 ? themeColors.danger : color3,
      bgColor: bgColor == defaultBgColor ? themeColors.background : bgColor,
    );
  }

  /// Creates a copy of [CalorieConfig] with theme-aware colors resolved from context.
  CalorieConfig withTheme(BuildContext context) {
    return withColors(CalorieBarColors.of(context));
  }

  double get totalTargetWeight =>
      targetWeight0 + targetWeight1 + targetWeight2 + targetWeight3;

  SegmentBreakdown segments() {
    final t = totalTargetWeight;
    final f0 = targetWeight0 / t;
    final f1 = targetWeight1 / t;
    final f2 = targetWeight2 / t;
    final f3 = targetWeight3 / t;

    return SegmentBreakdown(
      segFrac0: f0,
      segFrac1: f1,
      segFrac2: f2,
      segFrac3: f3,
      tick1Frac: f0,
      tick2Frac: f0 + f1,
      tick3Frac: f0 + f1 + f2,
    );
  }

  double numToFrac(double current) {
    final c = current.clamp(0.0, maxCalories);
    final s = segments();

    if (c <= tick1) {
      final p = (tick1 == 0) ? 0.0 : (c / tick1);
      return p * s.segFrac0;
    } else if (c <= tick2) {
      final p = (tick2 == tick1) ? 0.0 : ((c - tick1) / (tick2 - tick1));
      return s.tick1Frac + p * s.segFrac1;
    } else if (c <= tick3) {
      final p = (tick3 == tick2) ? 0.0 : ((c - tick2) / (tick3 - tick2));
      return s.tick2Frac + p * s.segFrac2;
    } else {
      final p = (maxCalories == tick3) ? 0.0 : ((c - tick3) / (maxCalories - tick3));
      return s.tick3Frac + p * s.segFrac3;
    }
  }

  Color colorForValue(double current) {
    if (current <= tick1) return color0;
    if (current <= tick2) return color1;
    if (current <= tick3) return color2;
    return color3;
  }

  double progressRatio(double calories) {
    if (tick1 <= 0) return 0.0;
    return (calories / tick1).clamp(0.0, 1.0);
  }

  bool isExceeded(double calories) => calories > tick3;

  /// Computes intensity-scaled heatmap cell color from configured thresholds.
  Color heatmapColorFor(double calories, [CalorieBarColors? overrideColors]) {
    final neutral = overrideColors?.neutral ?? color0;
    final transition = overrideColors?.transition ?? color1;
    final optimal = overrideColors?.optimal ?? color2;
    final over = overrideColors?.over ?? color3;
    final empty = overrideColors?.empty ?? bgColor;

    if (calories <= 0) return empty;
    if (calories <= tick1) {
      final alpha = (tick1 > 0 ? calories / tick1 : 1.0).clamp(0.2, 1.0);
      return neutral.withValues(alpha: alpha);
    } else if (calories <= tick2) {
      final range = tick2 - tick1;
      final alpha = (range > 0 ? 0.6 + ((calories - tick1) / range) * 0.4 : 1.0).clamp(0.6, 1.0);
      return transition.withValues(alpha: alpha);
    } else if (calories <= tick3) {
      final range = tick3 - tick2;
      final alpha = (range > 0 ? 0.4 + ((calories - tick2) / range) * 0.6 : 1.0).clamp(0.4, 1.0);
      return optimal.withValues(alpha: alpha);
    } else {
      final range = maxCalories - tick3;
      final alpha = (range > 0 ? 0.6 + ((calories - tick3) / range) * 0.4 : 1.0).clamp(0.6, 1.0);
      return over.withValues(alpha: alpha);
    }
  }

  String categoryLabelFor(double calories) {
    if (calories <= 0) return 'No entries';
    final t1 = trimTrailingZero(tick1);
    final t2 = trimTrailingZero(tick2);
    final t3 = trimTrailingZero(tick3);
    final t1Next = trimTrailingZero(tick1 + 1);
    final t2Next = trimTrailingZero(tick2 + 1);

    if (calories <= tick1) return 'Under (≤$t1 kcal)';
    if (calories <= tick2) return 'Transition ($t1Next-$t2 kcal)';
    if (calories <= tick3) return 'Optimal ($t2Next-$t3 kcal)';
    return 'Over Target (>$t3 kcal)';
  }

  List<({String label, Color color, bool isBordered})> legendBuckets([
    CalorieBarColors? overrideColors,
  ]) {
    final neutral = overrideColors?.neutral ?? color0;
    final transition = overrideColors?.transition ?? color1;
    final optimal = overrideColors?.optimal ?? color2;
    final over = overrideColors?.over ?? color3;
    final empty = overrideColors?.empty ?? bgColor;

    final t1 = _formatCompactKcal(tick1);
    final t2 = _formatCompactKcal(tick2);
    final t3 = _formatCompactKcal(tick3);

    return [
      (label: '0', color: empty, isBordered: true),
      (label: '≤$t1', color: neutral, isBordered: false),
      (label: '$t1-$t2', color: transition, isBordered: false),
      (label: '$t2-$t3', color: optimal, isBordered: false),
      (label: '>$t3', color: over, isBordered: false),
    ];
  }

  static String _formatCompactKcal(double value) {
    if (value >= 1000 && value % 100 == 0) {
      return '${trimTrailingZero(value / 1000)}k';
    }
    return trimTrailingZero(value);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalorieConfig &&
        other.tick1 == tick1 &&
        other.tick2 == tick2 &&
        other.tick3 == tick3 &&
        other.maxCalories == maxCalories &&
        other.targetWeight0 == targetWeight0 &&
        other.targetWeight1 == targetWeight1 &&
        other.targetWeight2 == targetWeight2 &&
        other.targetWeight3 == targetWeight3 &&
        other.color0 == color0 &&
        other.color1 == color1 &&
        other.color2 == color2 &&
        other.color3 == color3 &&
        other.bgColor == bgColor &&
        other.strokeWidth == strokeWidth &&
        other.animationDuration == animationDuration;
  }

  @override
  int get hashCode => Object.hash(
        tick1,
        tick2,
        tick3,
        maxCalories,
        targetWeight0,
        targetWeight1,
        targetWeight2,
        targetWeight3,
        color0,
        color1,
        color2,
        color3,
        bgColor,
        strokeWidth,
        animationDuration,
      );
}

final calorieConfigProvider =
    NotifierProvider<CalorieConfigNotifier, CalorieConfig>(
  CalorieConfigNotifier.new,
);

class CalorieConfigNotifier extends Notifier<CalorieConfig> {
  CalorieConfig _baseConfig = const CalorieConfig();

  @override
  CalorieConfig build() {
    final activeTheme = ref.watch(themeProvider);
    final themeData = Themes.getThemeData(activeTheme);
    final barColors =
        themeData.extension<CalorieBarColors>() ?? CalorieBarColors.light();

    return _baseConfig.withColors(barColors);
  }

  void updateTargets({
    double? tick1,
    double? tick2,
    double? tick3,
    double? maxCalories,
  }) {
    _baseConfig = _baseConfig.copyWith(
      tick1: tick1,
      tick2: tick2,
      tick3: tick3,
      maxCalories: maxCalories,
    );
    ref.invalidateSelf();
  }
}
