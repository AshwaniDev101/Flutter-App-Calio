import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/calorie_config.dart';
import '../../../../core/helpers/platform_helper.dart';
import 'calorie_bar_morph.dart';

class CalorieSemicircleProgressBarWidget extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final isWide = isWideLayout ?? PlatformHelper.isWideLayout(context);
    final effectiveSize = size ?? (isWide ? 280.0 : 220.0);
    final effectiveStrokeWidth = strokeWidth ?? (isWide ? 26.0 : 22.0);
    final watchedConfig = ref.watch(calorieConfigProvider);
    final baseConfig = config ?? watchedConfig;

    final effectiveConfig = baseConfig
        .copyWith(
          color0: color0,
          color1: color1,
          color2: color2,
          color3: color3,
          bgColor: bgColor,
          strokeWidth: effectiveStrokeWidth,
          animationDuration: animationDuration,
        )
        .withTheme(context);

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
