import 'package:flutter/material.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../core/theme/calorie_bar_colors.dart';

class CalorieBarData {
  final double current;
  final double fraction;
  final Color segmentColor;

  const CalorieBarData({
    required this.current,
    required this.fraction,
    required this.segmentColor,
  });
}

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

  CalorieConfig({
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

  /// Creates a copy of [CalorieConfig] with theme-aware colors resolved from context.
  CalorieConfig withTheme(BuildContext context) {
    final themeColors = CalorieBarColors.of(context);
    return CalorieConfig(
      tick1: tick1,
      tick2: tick2,
      tick3: tick3,
      maxCalories: maxCalories,
      targetWeight0: targetWeight0,
      targetWeight1: targetWeight1,
      targetWeight2: targetWeight2,
      targetWeight3: targetWeight3,
      color0: color0 == defaultColor0 ? themeColors.under : color0,
      color1: color1 == defaultColor1 ? themeColors.success : color1,
      color2: color2 == defaultColor2 ? themeColors.warning : color2,
      color3: color3 == defaultColor3 ? themeColors.danger : color3,
      bgColor: bgColor == defaultBgColor ? themeColors.background : bgColor,
      strokeWidth: strokeWidth,
      animationDuration: animationDuration,
    );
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

  Stream<CalorieBarData> watchCalorieBarData(double current) {
    final frac = numToFrac(current);
    final col = colorForValue(current);
    return Stream.value(CalorieBarData(
      current: current,
      fraction: frac,
      segmentColor: col,
    )).onErrorReturn(CalorieBarData(
      current: current,
      fraction: 0,
      segmentColor: color0,
    ));
  }
}
