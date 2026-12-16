import 'package:flutter/material.dart';

import '../../../core/theme/calorie_bar_colors.dart';
import '../logic/calorie_calculator.dart';

class CalorieCalculatorResultsColumn extends StatelessWidget {
  final int rangeLow;
  final int rangeHigh;
  final double bmr;
  final double tdee;
  final double weightKg;
  final double deficitKcal;
  final bool isBelowBmr;
  final Color targetColor;

  const CalorieCalculatorResultsColumn({
    super.key,
    required this.rangeLow,
    required this.rangeHigh,
    required this.bmr,
    required this.tdee,
    required this.weightKg,
    required this.deficitKcal,
    required this.isBelowBmr,
    required this.targetColor,
  });

  ShapeBorder _cardShape(ThemeData theme) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final barColors = CalorieBarColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: _cardShape(theme),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DAILY DIET TARGET RANGE (±100 KCAL)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        '$rangeLow–$rangeHigh',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: targetColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'kcal / day',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (isBelowBmr) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: barColors.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: barColors.danger.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: barColors.danger,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Low end of range is below your BMR. Increase daily activity rather than dropping below BMR.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildProjectionsCard(theme, barColors),
        const SizedBox(height: 12),
        _buildExplainedMetricCard(
          theme: theme,
          title: 'BMR (Organ Baseline)',
          value: '${bmr.round()} kcal',
          badgeText: 'Min daily floor',
          badgeColor: barColors.warning,
          description:
              'Minimum kcal your body needs at rest for vital organs. Going below this daily is over-dieting—increase daily activity instead of dropping below this floor.',
        ),
        const SizedBox(height: 12),
        _buildExplainedMetricCard(
          theme: theme,
          title: 'TDEE (Maintenance Ceiling)',
          value: '${tdee.round()} kcal',
          badgeText: 'Weight-steady cap',
          badgeColor: barColors.success,
          description:
              'Daily kcal cap to maintain your current weight with your chosen lifestyle. Eating above TDEE regularly increases weight; eating below creates a deficit.',
        ),
      ],
    );
  }

  Widget _buildExplainedMetricCard({
    required ThemeData theme,
    required String title,
    required String value,
    required String badgeText,
    required Color badgeColor,
    required String description,
  }) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: _cardShape(theme),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    badgeText,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectionsCard(ThemeData theme, CalorieBarColors barColors) {
    const milestones = [
      (label: '1 Week', days: 7),
      (label: '1 Month', days: 30),
      (label: '3 Months', days: 90),
      (label: '6 Months', days: 180),
      (label: '12 Months', days: 365),
    ];

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: _cardShape(theme),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'EXPECTED PACE & PROJECTION',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Change → Est. Weight',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...List.generate(milestones.length, (index) {
              final item = milestones[index];
              final delta = CalorieCalculatorMath.weightDeltaForDays(
                deficitKcal: deficitKcal,
                days: item.days,
              );
              final projectedWeight = (weightKg + delta).clamp(30.0, 300.0);
              final deltaColor = delta < -0.005
                  ? barColors.success
                  : delta > 0.005
                      ? barColors.warning
                      : theme.colorScheme.onSurfaceVariant;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == milestones.length - 1 ? 0 : 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.days == 7
                            ? '${delta >= 0 ? "+" : "-"}${delta.abs().toStringAsFixed(2)} kg'
                            : CalorieCalculatorMath.formatWeightDelta(delta),
                        textAlign: TextAlign.right,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: deltaColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant
                              .withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '${projectedWeight.toStringAsFixed(1)} kg',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            Divider(
              height: 22,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            Text(
              'Linear estimate (7,700 kcal/kg). Actual long-term loss slows slightly as BMR drops with weight—recalculate every 5 kg.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CalorieConversionNote extends StatelessWidget {
  const CalorieConversionNote({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 6,
        children: [
          Text(
            'Reference Energy Equivalents (Body Fat):',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '500 g ≈ 3,850 kcal  •  1 kg ≈ 7,700 kcal',
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
