import 'package:flutter/material.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../shared/menus/edit_delete_option_menu.dart';
import '../../home/models/food_stats.dart';
import 'day_card.dart';

class CalorieHistoryListview extends StatelessWidget {
  final List<DailyFoodStat> monthStats;
  final DateTime pageDateTime;
  final void Function(DateTime) onEdit;
  final void Function(DateTime) onDelete;

  const CalorieHistoryListview({
    super.key,
    required this.monthStats,
    required this.pageDateTime,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final sortedStats = List<DailyFoodStat>.from(monthStats)
      ..sort((a, b) {
        final dateA = DateTimeHelper.fromIsoDateString(a.date);
        final dateB = DateTimeHelper.fromIsoDateString(b.date);
        return dateB.compareTo(dateA);
      });

    final theme = Theme.of(context);

    if (sortedStats.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.history_rounded,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No Calorie Logs Yet',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Start logging your food intake from the home screen to view your progress history here.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Daily Logs',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                '${sortedStats.length} entries',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(top: 4, bottom: 20),
            itemCount: sortedStats.length,
            separatorBuilder: (context, index) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final entry = sortedStats[index];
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
        ),
      ],
    );
  }
}
