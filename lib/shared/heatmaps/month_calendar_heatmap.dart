import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/calorie_config.dart';
import '../../core/helpers/date_time_helper.dart';
import '../../core/models/food_stats.dart';
import '../../core/theme/calorie_bar_colors.dart';

/// A full 7-column Monday-first calendar month heatmap with weekday headers,
/// month navigation, and clickable day cells.
class MonthCalendarHeatmap extends ConsumerStatefulWidget {
  final DateTime currentDateTime;
  final Map<String, FoodStats> heatmapData;
  final ValueChanged<DateTime>? onDateSelected;
  final ValueChanged<DateTime>? onMonthChanged;
  final bool showLegend;
  final VoidCallback? onClose;

  const MonthCalendarHeatmap({
    super.key,
    required this.currentDateTime,
    required this.heatmapData,
    this.onDateSelected,
    this.onMonthChanged,
    this.showLegend = true,
    this.onClose,
  });

  @override
  ConsumerState<MonthCalendarHeatmap> createState() => _MonthCalendarHeatmapState();
}

class _MonthCalendarHeatmapState extends ConsumerState<MonthCalendarHeatmap> {
  static const List<String> _weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    _displayedMonth = DateTime(widget.currentDateTime.year, widget.currentDateTime.month, 1);
  }

  @override
  void didUpdateWidget(covariant MonthCalendarHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentDateTime.year != widget.currentDateTime.year ||
        oldWidget.currentDateTime.month != widget.currentDateTime.month) {
      setState(() {
        _displayedMonth = DateTime(widget.currentDateTime.year, widget.currentDateTime.month, 1);
      });
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + delta, 1);
    });
    widget.onMonthChanged?.call(_displayedMonth);
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _displayedMonth = DateTime(now.year, now.month, 1);
    });
    widget.onMonthChanged?.call(_displayedMonth);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heatmapColors = context.heatmapColors;
    final timeline = ref.watch(calorieGoalTimelineProvider);
    final activeConfig = ref.watch(calorieConfigProvider);
    final now = DateTime.now();

    final firstOfMonth = DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final leadingEmpty = firstOfMonth.weekday - 1; // Monday = 1 -> 0 leading blanks
    final daysInMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final totalSlots = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
    final weekCount = totalSlots ~/ 7;

    final isViewingCurrentMonth =
        _displayedMonth.year == now.year && _displayedMonth.month == now.month;

    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(theme, isViewingCurrentMonth),
            const SizedBox(height: 14),
            _buildWeekdayHeader(theme),
            const SizedBox(height: 8),
            for (int week = 0; week < weekCount; week++) ...[
              if (week > 0) const SizedBox(height: 6),
              Row(
                children: [
                  for (int col = 0; col < 7; col++) ...[
                    if (col > 0) const SizedBox(width: 6),
                    _buildSlot(
                      context: context,
                      slotIndex: week * 7 + col,
                      leadingEmpty: leadingEmpty,
                      daysInMonth: daysInMonth,
                      now: now,
                      timeline: timeline,
                      heatmapColors: heatmapColors,
                    ),
                  ],
                ],
              ),
            ],
            if (widget.showLegend) ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
              const SizedBox(height: 10),
              _buildLegend(theme, heatmapColors, activeConfig),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, bool isViewingCurrentMonth) {
    final monthYearText = '${DateTimeHelper.getMonthName(_displayedMonth)} ${_displayedMonth.year}';

    return Row(
      children: [
        Icon(
          Icons.calendar_month_rounded,
          size: 20,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            monthYearText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        if (!isViewingCurrentMonth) ...[
          TextButton(
            onPressed: _jumpToToday,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(0, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Today', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 4),
        ],
        _HeaderIconButton(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Previous month',
          onTap: () => _changeMonth(-1),
        ),
        const SizedBox(width: 4),
        _HeaderIconButton(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Next month',
          onTap: () => _changeMonth(1),
        ),
        if (widget.onClose != null) ...[
          const SizedBox(width: 4),
          _HeaderIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Close',
            onTap: widget.onClose!,
          ),
        ],
      ],
    );
  }

  Widget _buildWeekdayHeader(ThemeData theme) {
    return Row(
      children: [
        for (int i = 0; i < _weekdayLabels.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Center(
              child: Text(
                _weekdayLabels[i],
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: i >= 5
                      ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSlot({
    required BuildContext context,
    required int slotIndex,
    required int leadingEmpty,
    required int daysInMonth,
    required DateTime now,
    required CalorieGoalTimeline timeline,
    required CalorieBarColors heatmapColors,
  }) {
    final dayNumber = slotIndex - leadingEmpty + 1;
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const Expanded(
        child: AspectRatio(aspectRatio: 1, child: SizedBox.shrink()),
      );
    }

    final date = DateTime(_displayedMonth.year, _displayedMonth.month, dayNumber);
    final dateKey = DateTimeHelper.toHeatmapKey(date);
    final calories = widget.heatmapData[dateKey]?.calories ?? 0.0;
    final dayConfig = timeline.configForDate(date);
    final cellColor = dayConfig.heatmapColorFor(calories, heatmapColors);
    final isToday = DateTimeHelper.isSameDate(date, now);
    final isSelected = DateTimeHelper.isSameDate(date, widget.currentDateTime);

    return Expanded(
      child: AspectRatio(
        aspectRatio: 1,
        child: _CalendarDayCell(
          date: date,
          calories: calories,
          color: cellColor,
          isToday: isToday,
          isSelected: isSelected,
          categoryName: dayConfig.categoryLabelFor(calories),
          onTap: () => widget.onDateSelected?.call(date),
        ),
      ),
    );
  }

  Widget _buildLegend(
    ThemeData theme,
    CalorieBarColors colors,
    CalorieConfig config,
  ) {
    final legendItems = config.legendBuckets(colors);

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: legendItems.map((item) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: BorderRadius.circular(3),
                border: item.isBordered
                    ? Border.all(
                        color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                        width: 0.8,
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              item.label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  final DateTime date;
  final double calories;
  final Color color;
  final bool isToday;
  final bool isSelected;
  final String categoryName;
  final VoidCallback onTap;

  const _CalendarDayCell({
    required this.date,
    required this.calories,
    required this.color,
    required this.isToday,
    required this.isSelected,
    required this.categoryName,
    required this.onTap,
  });

  Color _getContrastTextColor(Color bgColor, BuildContext context) {
    if (bgColor == context.heatmapColors.empty || bgColor.a < 0.15) {
      return Theme.of(context).colorScheme.onSurface;
    }
    return bgColor.computeLuminance() > 0.45 ? Colors.black87 : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = _getContrastTextColor(color, context);
    final formattedDate = DateTimeHelper.toDDMMYYYY(date);
    final tooltipMessage = calories > 0
        ? '$formattedDate · ${calories.round()} kcal ($categoryName)'
        : '$formattedDate · No entries';

    return Tooltip(
      message: tooltipMessage,
      waitDuration: const Duration(milliseconds: 250),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected
                ? theme.colorScheme.primary
                : isToday
                    ? theme.colorScheme.primary.withValues(alpha: 0.75)
                    : theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
            width: isSelected ? 2.0 : (isToday ? 1.4 : 0.7),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              '${date.day}',
              style: theme.textTheme.labelMedium?.copyWith(
                fontSize: 12,
                fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
