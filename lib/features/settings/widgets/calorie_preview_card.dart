import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/theme/calorie_bar_colors.dart';
import '../../../shared/calorie_bar/calorie_bar_rounded.dart';

class CaloriePreviewCard extends ConsumerWidget {
  final CalorieConfig draftConfig;
  final double maxScale;
  final double sampleIntakeKcal;
  final bool isWide;
  final ValueChanged<double> onSampleIntakeChanged;

  const CaloriePreviewCard({
    super.key,
    required this.draftConfig,
    required this.maxScale,
    required this.sampleIntakeKcal,
    required this.isWide,
    required this.onSampleIntakeChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final barColors = CalorieBarColors.of(context);
    final relativeTickSpacing = ref.watch(relativeTickSpacingProvider);
    final boundedMaxScale = math.max(100.0, maxScale);
    final clampedSample = sampleIntakeKcal.clamp(0.0, boundedMaxScale);
    final resolvedConfig = draftConfig
        .copyWith(useRelativeTickSpacing: relativeTickSpacing)
        .withColors(barColors);
    final activeColor = resolvedConfig.colorForValue(clampedSample);
    final statusLabel = resolvedConfig.categoryLabelFor(clampedSample);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(isWide ? 18 : 14),
        child: Column(
          children: [
            Text(
              'Preview',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            CalorieSemicircleProgressBarWidget(
              current: clampedSample,
              config: resolvedConfig.copyWith(animationDuration: Duration.zero),
              size: isWide ? 240 : 210,
              isWideLayout: isWide,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: activeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: activeColor.withValues(alpha: 0.4)),
              ),
              child: Text(
                statusLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Sample Logged Intake',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${clampedSample.round()} kcal',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: activeColor,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: activeColor,
                inactiveTrackColor: theme.colorScheme.surfaceContainerHighest,
                thumbColor: activeColor,
                overlayColor: activeColor.withValues(alpha: 0.16),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              ),
              child: Slider(
                key: const ValueKey('sample_intake_slider'),
                value: clampedSample,
                min: 0,
                max: boundedMaxScale,
                onChanged: (v) => onSampleIntakeChanged(v.roundToDouble()),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Relative Tick Spacing',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Switch(
                  key: const ValueKey('preview_relative_tick_spacing_switch'),
                  value: relativeTickSpacing,
                  onChanged: (value) {
                    ref
                        .read(relativeTickSpacingProvider.notifier)
                        .setRelativeTickSpacing(value);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
