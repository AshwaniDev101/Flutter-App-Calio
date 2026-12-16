import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/date_time_helper.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/models/food_stats.dart';
import '../../../shared/menus/edit_delete_option_menu.dart';

class DayCard extends ConsumerWidget {
  final DateTime dateTime;
  final FoodStats foodStats;
  final EditDeleteOptionMenuWidget editDeleteOptionMenu;

  const DayCard({
    super.key,
    required this.dateTime,
    required this.foodStats,
    required this.editDeleteOptionMenu,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final config = ref.watch(
      calorieConfigForDateKeyProvider(DateTimeHelper.toIsoDateString(dateTime)),
    );
    final weekdayName = DateFormat('EEE').format(dateTime);
    final formattedDate = DateFormat('d MMM, y').format(dateTime);

    final statusInfo = _getStatusInfo(foodStats.calories, config);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Left color accent bar corresponding to status
              // Container(
              //   width: 5,
              //   color: statusInfo.textColor,
              // ),

              const SizedBox(width: 12),

              // Circular progress indicator
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _buildProgressCircle(theme, config),
              ),

              const SizedBox(width: 12),

              // Middle column with dates and calorie numbers
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Date display
                      Text(
                        '$formattedDate ($weekdayName)',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),

                      const SizedBox(height: 3),

                      // Calories main text
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            trimTrailingZero(foodStats.calories),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'kcal',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '/ ${trimTrailingZero(config.minCalories)}-${trimTrailingZero(config.maxTargetCalories)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.7),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 3),

                      // Status pill badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusInfo.backgroundColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              statusInfo.icon,
                              size: 12,
                              color: statusInfo.textColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              statusInfo.label,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: statusInfo.textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Action popup menu button
              Padding(
                padding: const EdgeInsets.only(right: 6, top: 8),
                child: Align(
                  alignment: Alignment.topRight,
                  child: editDeleteOptionMenu,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCircle(ThemeData theme, CalorieConfig config) {
    final progress = getProgressRatio(foodStats, config: config);
    final clampedProgress = progress > 1.0 ? 1.0 : progress;

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 350),
      tween: Tween(begin: 0, end: clampedProgress),
      builder: (context, animatedValue, _) {
        return Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              height: 42,
              width: 42,
              child: CircularProgressIndicator(
                strokeWidth: 4,
                value: 1,
                color: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            SizedBox(
              height: 42,
              width: 42,
              child: CircularProgressIndicator(
                strokeWidth: 4,
                value: animatedValue,
                strokeCap: StrokeCap.round,
                color: getProgressCircleColor(foodStats, config: config),
              ),
            ),
            Text(
              '${(progress * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 10.5,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        );
      },
    );
  }

  _DayStatusInfo _getStatusInfo(double calories, CalorieConfig config) {
    final minTarget = config.minCalories;
    final idealTarget = config.idealCalories;
    final maxTarget = config.maxTargetCalories;

    if (calories < minTarget) {
      final diff = (minTarget - calories).round();
      return _DayStatusInfo(
        label: diff > 0 ? 'Unhealthy (-$diff kcal)' : 'Unhealthy',
        icon: Icons.south_rounded,
        textColor: config.color0,
        backgroundColor: config.color0.withValues(alpha: 0.14),
      );
    } else if (calories <= idealTarget) {
      return _DayStatusInfo(
        label: 'On Track',
        icon: Icons.check_circle_rounded,
        textColor: config.color1,
        backgroundColor: config.color1.withValues(alpha: 0.15),
      );
    } else if (calories <= maxTarget) {
      final diff = (calories - idealTarget).round();
      return _DayStatusInfo(
        label: 'Over (+$diff kcal)',
        icon: Icons.info_rounded,
        textColor: config.color2,
        backgroundColor: config.color2.withValues(alpha: 0.16),
      );
    } else {
      final diff = (calories - maxTarget).round();
      return _DayStatusInfo(
        label: 'Weigh Gained (+$diff kcal)',
        icon: Icons.warning_rounded,
        textColor: config.color3,
        backgroundColor: config.color3.withValues(alpha: 0.15),
      );
    }
  }
}

class _DayStatusInfo {
  final String label;
  final IconData icon;
  final Color textColor;
  final Color backgroundColor;

  _DayStatusInfo({
    required this.label,
    required this.icon,
    required this.textColor,
    required this.backgroundColor,
  });
}
