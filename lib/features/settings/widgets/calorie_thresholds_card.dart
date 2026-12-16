import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/theme/calorie_bar_colors.dart';
import '../logic/calorie_calculator.dart';

class CalorieThresholdsCard extends StatelessWidget {
  final double minGoal;
  final double maxGoal;
  final double exceeded;
  final double maxScale;
  final bool controlsLocked;

  final TextEditingController minGoalController;
  final TextEditingController maxGoalController;
  final TextEditingController exceededController;
  final TextEditingController maxScaleController;

  final double? Function(String raw) parsePositive;
  final VoidCallback onTextEdited;
  final void Function(double nextStart, double nextEnd) onGoalRangeChanged;
  final ValueChanged<double> onExceededChanged;
  final ValueChanged<double> onMaxScaleChanged;
  final VoidCallback onSubmit;

  const CalorieThresholdsCard({
    super.key,
    required this.minGoal,
    required this.maxGoal,
    required this.exceeded,
    required this.maxScale,
    required this.controlsLocked,
    required this.minGoalController,
    required this.maxGoalController,
    required this.exceededController,
    required this.maxScaleController,
    required this.parsePositive,
    required this.onTextEdited,
    required this.onGoalRangeChanged,
    required this.onExceededChanged,
    required this.onMaxScaleChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final barColors = CalorieBarColors.of(context);
    const minGap = CalorieCalculatorMath.minThresholdGap;

    final goalMinBound = minGoal < 400 ? 0.0 : 400.0;
    final goalMaxBound = math.max(goalMinBound + 200.0, exceeded - minGap);
    final goalStart = minGoal.clamp(goalMinBound, goalMaxBound);
    final goalEnd = maxGoal.clamp(goalStart, goalMaxBound);
    final goalSpan = goalMaxBound - goalMinBound;
    final goalDivisions =
        goalSpan >= 50 ? (goalSpan / 25).round().clamp(1, 300) : null;

    final exceededMinBound = maxGoal + minGap;
    final exceededMaxBound =
        math.max(exceededMinBound + 100.0, maxScale - minGap);
    final exceededVal = exceeded.clamp(exceededMinBound, exceededMaxBound);
    final exceededSpan = exceededMaxBound - exceededMinBound;
    final exceededDivisions =
        exceededSpan >= 50 ? (exceededSpan / 25).round().clamp(1, 300) : null;

    final scaleMinBound = exceeded + minGap;
    final scaleMaxBound =
        math.max(scaleMinBound + 500.0, math.max(5000.0, maxScale));
    final scaleVal = maxScale.clamp(scaleMinBound, scaleMaxBound);
    final scaleSpan = scaleMaxBound - scaleMinBound;
    final scaleDivisions =
        scaleSpan >= 50 ? (scaleSpan / 50).round().clamp(1, 300) : null;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: CalorieThresholdField(
                    key: const ValueKey('min_goal_field'),
                    controller: minGoalController,
                    label: 'Min Goal',
                    accentColor: barColors.under,
                    enabled: !controlsLocked,
                    onChanged: (_) => onTextEdited(),
                    validator: (value) {
                      final minVal = parsePositive(value ?? '');
                      if (minVal == null) return 'Enter > 0';
                      final maxVal = parsePositive(maxGoalController.text);
                      if (maxVal != null && minVal >= maxVal) {
                        return 'Must be < Max Goal';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CalorieThresholdField(
                    key: const ValueKey('max_goal_field'),
                    controller: maxGoalController,
                    label: 'Max Goal',
                    accentColor: barColors.success,
                    enabled: !controlsLocked,
                    onChanged: (_) => onTextEdited(),
                    validator: (value) {
                      final maxVal = parsePositive(value ?? '');
                      if (maxVal == null) return 'Enter > 0';
                      final minVal = parsePositive(minGoalController.text);
                      if (minVal != null && maxVal <= minVal) {
                        return 'Must be > Min Goal';
                      }
                      final excVal = parsePositive(exceededController.text);
                      if (excVal != null && maxVal >= excVal) {
                        return 'Must be < Exceeded';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: barColors.success,
                inactiveTrackColor: theme.colorScheme.surfaceContainerHighest,
                thumbColor: barColors.success,
                overlayColor: barColors.success.withValues(alpha: 0.16),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: RangeSlider(
                key: const ValueKey('goal_range_slider'),
                values: RangeValues(goalStart, goalEnd),
                min: goalMinBound,
                max: goalMaxBound,
                divisions: goalDivisions,
                labels: RangeLabels(
                  '${trimTrailingZero(goalStart)} kcal',
                  '${trimTrailingZero(goalEnd)} kcal',
                ),
                onChanged: controlsLocked
                    ? null
                    : (values) {
                        double snap(double v) => (v / 25).round() * 25.0;
                        var nextStart =
                            snap(values.start).clamp(goalMinBound, goalMaxBound);
                        var nextEnd =
                            snap(values.end).clamp(goalMinBound, goalMaxBound);

                        if (nextEnd - nextStart < minGap) {
                          final startMovedMore =
                              (nextStart - minGoal).abs() >
                                  (nextEnd - maxGoal).abs();
                          if (startMovedMore) {
                            nextStart = (nextEnd - minGap)
                                .clamp(goalMinBound, goalMaxBound);
                            if (nextEnd - nextStart < minGap) {
                              nextEnd = (nextStart + minGap)
                                  .clamp(goalMinBound, goalMaxBound);
                            }
                          } else {
                            nextEnd = (nextStart + minGap)
                                .clamp(goalMinBound, goalMaxBound);
                            if (nextEnd - nextStart < minGap) {
                              nextStart = (nextEnd - minGap)
                                  .clamp(goalMinBound, goalMaxBound);
                            }
                          }
                        }
                        onGoalRangeChanged(nextStart, nextEnd);
                      },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: CalorieThresholdField(
                    key: const ValueKey('exceeded_field'),
                    controller: exceededController,
                    label: 'Exceeded',
                    accentColor: barColors.warning,
                    enabled: !controlsLocked,
                    onChanged: (_) => onTextEdited(),
                    validator: (value) {
                      final excVal = parsePositive(value ?? '');
                      if (excVal == null) return 'Enter > 0';
                      final maxVal = parsePositive(maxGoalController.text);
                      if (maxVal != null && excVal <= maxVal) {
                        return 'Must be > Max Goal';
                      }
                      final scaleVal = parsePositive(maxScaleController.text);
                      if (scaleVal != null && excVal >= scaleVal) {
                        return 'Must be < Max Scale';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CalorieThresholdField(
                    key: const ValueKey('max_scale_field'),
                    controller: maxScaleController,
                    label: 'Max Scale',
                    accentColor: barColors.danger,
                    enabled: !controlsLocked,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => onTextEdited(),
                    onFieldSubmitted: (_) => onSubmit(),
                    validator: (value) {
                      final scaleVal = parsePositive(value ?? '');
                      if (scaleVal == null) return 'Enter > 0';
                      final excVal = parsePositive(exceededController.text);
                      if (excVal != null && scaleVal <= excVal) {
                        return 'Must be > Exceeded';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: barColors.warning,
                      inactiveTrackColor:
                          theme.colorScheme.surfaceContainerHighest,
                      thumbColor: barColors.warning,
                      overlayColor: barColors.warning.withValues(alpha: 0.16),
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 8),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 14),
                    ),
                    child: Slider(
                      key: const ValueKey('exceeded_slider'),
                      value: exceededVal,
                      min: exceededMinBound,
                      max: exceededMaxBound,
                      divisions: exceededDivisions,
                      label: '${trimTrailingZero(exceededVal)} kcal',
                      onChanged: controlsLocked
                          ? null
                          : (value) {
                              final snapped = ((value / 25).round() * 25.0)
                                  .clamp(exceededMinBound, exceededMaxBound);
                              onExceededChanged(snapped);
                            },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: barColors.danger,
                      inactiveTrackColor:
                          theme.colorScheme.surfaceContainerHighest,
                      thumbColor: barColors.danger,
                      overlayColor: barColors.danger.withValues(alpha: 0.16),
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 8),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 14),
                    ),
                    child: Slider(
                      key: const ValueKey('max_scale_slider'),
                      value: scaleVal,
                      min: scaleMinBound,
                      max: scaleMaxBound,
                      divisions: scaleDivisions,
                      label: '${trimTrailingZero(scaleVal)} kcal',
                      onChanged: controlsLocked
                          ? null
                          : (value) {
                              final snapped = ((value / 50).round() * 50.0)
                                  .clamp(scaleMinBound, scaleMaxBound);
                              onMaxScaleChanged(snapped);
                            },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CalorieThresholdField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final Color accentColor;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final String? Function(String?) validator;

  const CalorieThresholdField({
    super.key,
    required this.controller,
    required this.label,
    required this.accentColor,
    required this.enabled,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.onFieldSubmitted,
    required this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: textInputAction,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      decoration: InputDecoration(
        labelText: label,
        suffixText: 'kcal',
        prefixIcon: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor:
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
      ),
      validator: validator,
    );
  }
}
