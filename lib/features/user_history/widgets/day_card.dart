import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/config/app_settings.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/theme/dynamic_palette_colors.dart';
import '../../../shared/menus/edit_delete_option_menu.dart';
import '../../home/models/food_stats.dart';
import '../models/week_stats.dart';

class DayCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weekdayName = DateFormat('EEE').format(dateTime);
    final formattedDate = DateFormat('d MMM, y').format(dateTime);
    final weekNum = WeekStats.getWeekInTheYear(dateTime);
    final Color cardAccentColor = context.dynamicPaletteColors.colorOnWeek(dateTime);

    final statusInfo = _getStatusInfo(foodStats.calories);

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
              // Left color accent bar corresponding to the week palette
              Container(
                width: 5,
                color: cardAccentColor,
              ),

              const SizedBox(width: 12),

              // Circular progress indicator
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _buildProgressCircle(theme),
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
                      // Date and week badge row
                      Row(
                        children: [
                          Text(
                            '$formattedDate ($weekdayName)',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: cardAccentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Wk $weekNum',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: cardAccentColor,
                              ),
                            ),
                          ),
                        ],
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
                            '/ ${AppSettings.atLeastCalories}-${AppSettings.atMaxCalories}',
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

  Widget _buildProgressCircle(ThemeData theme) {
    final progress = getProgressRatio(foodStats);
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
                color: getProgressCircleColor(foodStats),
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

  _DayStatusInfo _getStatusInfo(double calories) {
    const minTarget = AppSettings.atLeastCalories;
    const maxTarget = AppSettings.atMaxCalories;

    if (calories < minTarget) {
      final diff = (minTarget - calories).round();
      return _DayStatusInfo(
        label: diff > 0 ? 'Under Target (-$diff kcal)' : 'Under Target',
        icon: Icons.south_rounded,
        textColor: Colors.blue.shade700,
        backgroundColor: Colors.blue.withValues(alpha: 0.12),
      );
    } else if (calories <= 1700) {
      return _DayStatusInfo(
        label: 'Optimal',
        icon: Icons.check_circle_rounded,
        textColor: Colors.green.shade700,
        backgroundColor: Colors.green.withValues(alpha: 0.15),
      );
    } else if (calories <= maxTarget) {
      final diff = (calories - 1700).round();
      return _DayStatusInfo(
        label: 'Moderate (+${diff} kcal)',
        icon: Icons.info_rounded,
        textColor: Colors.amber.shade900,
        backgroundColor: Colors.amber.withValues(alpha: 0.18),
      );
    } else {
      final diff = (calories - maxTarget).round();
      return _DayStatusInfo(
        label: 'Exceeded (+${diff} kcal)',
        icon: Icons.warning_rounded,
        textColor: Colors.red.shade700,
        backgroundColor: Colors.red.withValues(alpha: 0.15),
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
