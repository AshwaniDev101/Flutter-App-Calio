import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/date_time_helper.dart';
import '../../../core/models/food_stats.dart';
import '../../../core/theme/calorie_bar_colors.dart';
import '../../../shared/menus/edit_delete_option_menu.dart';
import '../models/month_stats.dart';
import 'day_card.dart';

class MonthAccordionCard extends ConsumerWidget {
  final MonthStats monthStats;
  final bool isExpanded;
  final VoidCallback onToggleExpansion;
  final void Function(DateTime) onEdit;
  final void Function(DateTime) onDelete;

  const MonthAccordionCard({
    super.key,
    required this.monthStats,
    required this.isExpanded,
    required this.onToggleExpansion,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final timeline = ref.watch(calorieGoalTimelineProvider);
    final numberFormatter = NumberFormat('#,###');

    final totalCal = monthStats.foodStats.calories.round();
    final avgDaily = monthStats.dailyAverage.round();
    final daysTracked = monthStats.daysTracked;
    final daysInMonth = monthStats.daysInMonth;

    double minTargetSum = 0;
    double maxTargetSum = 0;
    for (int day = 1; day <= daysInMonth; day++) {
      final dayConfig = timeline.configForDate(
        DateTime(monthStats.year, monthStats.month, day),
      );
      minTargetSum += dayConfig.minCalories;
      maxTargetSum += dayConfig.maxTargetCalories;
    }

    final maxMonthlyCal = maxTargetSum.round();
    final minMonthlyCal = minTargetSum.round();
    final progressRatio =
        maxMonthlyCal > 0 ? (totalCal / maxMonthlyCal).clamp(0.0, 1.0) : 0.0;

    final bool isOnTarget = totalCal >= minMonthlyCal && totalCal <= maxMonthlyCal;
    final bool isOver = totalCal > maxMonthlyCal;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded
              ? theme.colorScheme.primary.withValues(alpha: 0.5)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
          width: isExpanded ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Row (Clickable to Expand / Collapse)
            InkWell(
              onTap: onToggleExpansion,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.calendar_month_rounded,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Month Name & Year
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                monthStats.monthName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$daysTracked / $daysInMonth days logged',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Total Calories Badge
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  numberFormatter.format(totalCal),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'kcal',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '~$avgDaily kcal/day',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(width: 8),

                        // Animated Expansion Arrow Icon
                        AnimatedRotation(
                          turns: isExpanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Progress indicator bar in header
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: progressRatio,
                        minHeight: 4,
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        color: isOver
                            ? CalorieBarColors.of(context).danger
                            : (isOnTarget
                                ? CalorieBarColors.of(context).success
                                : theme.colorScheme.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Expanded Section (Daily Logs for this Month)
            if (isExpanded) ...[
              Divider(
                height: 1,
                thickness: 1,
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
              ),

              Container(
                color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.3),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section Title: Daily Logs
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                      child: Row(
                        children: [
                          Icon(
                            Icons.format_list_bulleted_rounded,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Daily Logs',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${monthStats.dailyStatsList.length} entries',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Daily log cards
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: monthStats.dailyStatsList.length,
                      itemBuilder: (context, index) {
                        final entry = monthStats.dailyStatsList[index];
                        final cardDateTime = DateTimeHelper.fromIsoDateString(entry.date);

                        return DayCard(
                          dateTime: cardDateTime,
                          foodStats: FoodStats(calories: entry.totalCalories),
                          editDeleteOptionMenu: EditDeleteOptionMenuWidget(
                            onEdit: () => onEdit(cardDateTime),
                            onDelete: () => onDelete(cardDateTime),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
