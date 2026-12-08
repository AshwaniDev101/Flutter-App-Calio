import 'package:flutter/material.dart';

import '../../../../core/config/calorie_config.dart';
import 'calorie_bar_morph.dart';

class CalorieLinearProgressBarWidget extends StatelessWidget {
  final double current;
  final CalorieConfig? config;
  final double height;
  final bool showTicks;

  const CalorieLinearProgressBarWidget({
    super.key,
    required this.current,
    this.config,
    this.height = 16,
    this.showTicks = true,
  });

  @override
  Widget build(BuildContext context) {
    return CalorieBarMorphWidget(
      current: current,
      morphProgress: 0.0,
      config: config,
      showTicks: showTicks,
      strokeWidth: height,
    );
  }
}
