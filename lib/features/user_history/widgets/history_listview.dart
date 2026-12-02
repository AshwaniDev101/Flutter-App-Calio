import 'package:flutter/material.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../database/drift/local_database.dart';
import '../../../shared/menus/edit_delete_option_menu.dart';
import '../../calorie_counter/models/food_stats.dart';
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
        final dateA = DateTimeHelper.fromDayMonthId(a.dayId, pageDateTime.year);
        final dateB = DateTimeHelper.fromDayMonthId(b.dayId, pageDateTime.year);
        return dateB.compareTo(dateA);
      });

    final theme = Theme.of(context);

    if (sortedStats.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            'No data for this month yet',
            style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      itemCount: sortedStats.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = sortedStats[index];
        final cardDateTime = DateTimeHelper.fromDayMonthId(entry.dayId, pageDateTime.year);

        return DayCard(
          dateTime: cardDateTime,
          foodStats: FoodStats(calories: entry.totalCalories),
          editDeleteOptionMenu: EditDeleteOptionMenuWidget(
            onEdit: () => onEdit(cardDateTime),
            onDelete: () => onDelete(cardDateTime),
          ),
        );
      },
    );
  }
}
