import 'package:flutter/material.dart';

import 'calorie_bar_morph.dart';
import 'calorie_config.dart';

class CalorieSemicircleProgressBarWidget extends StatelessWidget {
  final double current;
  final double size;
  final double strokeWidth;

  final Color? color0;
  final Color? color1;
  final Color? color2;
  final Color? color3;
  final Color? bgColor;

  final bool showCenterPercent;
  final Duration animationDuration;
  final CalorieConfig? config;

  const CalorieSemicircleProgressBarWidget({
    super.key,
    required this.current,
    this.size = 220,
    this.strokeWidth = 22,
    this.color0,
    this.color1,
    this.color2,
    this.color3,
    this.bgColor,
    this.showCenterPercent = true,
    this.animationDuration = const Duration(milliseconds: 600),
    this.config,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveConfig = config ??
        CalorieConfig(
          color0: color0 ?? CalorieConfig().color0,
          color1: color1 ?? CalorieConfig().color1,
          color2: color2 ?? CalorieConfig().color2,
          color3: color3 ?? CalorieConfig().color3,
          bgColor: bgColor ?? CalorieConfig().bgColor,
          strokeWidth: strokeWidth,
          animationDuration: animationDuration,
        );

    return CalorieBarMorphWidget(
      current: current,
      morphProgress: 1.0,
      config: effectiveConfig,
      size: size,
      strokeWidth: strokeWidth,
      showCenterPercent: showCenterPercent,
    );
  }
}
