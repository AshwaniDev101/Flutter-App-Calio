import 'package:flutter/material.dart';

import '../../../../core/helpers/platform_helper.dart';
import 'calorie_bar_morph.dart';
import 'calorie_config.dart';

class CalorieSemicircleProgressBarWidget extends StatelessWidget {
  final double current;
  final double? size;
  final double? strokeWidth;
  final bool? isWideLayout;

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
    this.size,
    this.strokeWidth,
    this.isWideLayout,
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
    final isWide = isWideLayout ?? PlatformHelper.isWideLayout(context);
    final effectiveSize = size ?? (isWide ? 280.0 : 220.0);
    final effectiveStrokeWidth = strokeWidth ?? (isWide ? 26.0 : 22.0);

    final effectiveConfig = (config ??
        CalorieConfig(
          color0: color0 ?? CalorieConfig().color0,
          color1: color1 ?? CalorieConfig().color1,
          color2: color2 ?? CalorieConfig().color2,
          color3: color3 ?? CalorieConfig().color3,
          bgColor: bgColor ?? CalorieConfig().bgColor,
          strokeWidth: effectiveStrokeWidth,
          animationDuration: animationDuration,
        )).withTheme(context);

    return CalorieBarMorphWidget(
      current: current,
      morphProgress: 1.0,
      config: effectiveConfig,
      size: effectiveSize,
      strokeWidth: effectiveStrokeWidth,
      showCenterPercent: showCenterPercent,
      isWideLayout: isWide,
    );
  }
}
