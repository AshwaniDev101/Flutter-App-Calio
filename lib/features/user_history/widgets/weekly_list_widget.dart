import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/theme/dynamic_palette_colors.dart';
import '../models/week_stats.dart';

class WeeklyListWidget extends ConsumerWidget {
  final List<WeekStats> weekStatsList;

  const WeeklyListWidget({super.key, required this.weekStatsList});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (weekStatsList.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final timeline = ref.watch(calorieGoalTimelineProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Icon(
                Icons.date_range_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Weekly Summary',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                '${weekStatsList.length} ${weekStatsList.length == 1 ? 'week' : 'weeks'}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: weekStatsList.length,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemBuilder: (context, index) {
              final weekStats = weekStatsList[index];
              final accentColor =
                  context.dynamicPaletteColors.colorAtIndex(weekStats.weekNumber);
              final totalCal = weekStats.foodStats.calories.round();
              final avgDaily = (totalCal / 7).round();
              final formatter = NumberFormat('#,###');

              final weekDays = WeekStats.datesForWeek(weekStats.year, weekStats.weekNumber);
              double minTargetSum = 0;
              double maxTargetSum = 0;
              for (final day in weekDays) {
                final dayConfig = timeline.configForDate(day);
                minTargetSum += dayConfig.minCalories;
                maxTargetSum += dayConfig.maxTargetCalories;
              }
              final minWeeklyTarget = minTargetSum.round();
              final maxWeeklyTarget = maxTargetSum.round();

              final bool isOnTarget =
                  totalCal >= minWeeklyTarget && totalCal <= maxWeeklyTarget;
              final bool isOver = totalCal > maxWeeklyTarget;

              return Container(
                width: 145,
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Week ${weekStats.weekNumber}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: accentColor,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        Icon(
                          isOnTarget
                              ? Icons.check_circle_outline_rounded
                              : (isOver
                                  ? Icons.warning_amber_rounded
                                  : Icons.info_outline_rounded),
                          size: 14,
                          color: isOnTarget
                              ? Colors.green
                              : (isOver ? Colors.orange : theme.colorScheme.primary),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              formatter.format(totalCal),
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
                                fontSize: 10,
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: (totalCal / maxWeeklyTarget).clamp(0.0, 1.0),
                        minHeight: 4,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        color: isOver
                            ? Colors.red
                            : (isOnTarget ? Colors.green : accentColor),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
