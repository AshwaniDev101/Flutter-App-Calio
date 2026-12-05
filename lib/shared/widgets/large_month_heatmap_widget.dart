import 'package:flutter/material.dart';
import '../../core/helpers/date_time_helper.dart';
import '../../core/theme/heatmap_theme_colors.dart';
import '../../features/home/models/food_stats.dart';

/// A full-size calendar heatmap widget designed for desktop layouts.
///
/// Displays a standard 7-column calendar matrix (Monday–Sunday or Sunday–Saturday)
/// with perfect square day cells, month navigation controls, heatmap calorie data per day,
/// hover tooltips, day selection callbacks, and an intensity legend.
class LargeMonthHeatmapWidget extends StatefulWidget {
  final DateTime currentDateTime;
  final Map<String, FoodStats> heatmapData;
  final ValueChanged<DateTime>? onDateSelected;
  final ValueChanged<DateTime>? onMonthChanged;
  final bool showControls;
  final bool showLegend;
  final int startDayOfWeek; // 1 = Monday, 7 = Sunday
  final double? cellHeight;
  final double cellAspectRatio; // 1.0 for perfect square cells

  const LargeMonthHeatmapWidget({
    super.key,
    required this.currentDateTime,
    required this.heatmapData,
    this.onDateSelected,
    this.onMonthChanged,
    this.showControls = true,
    this.showLegend = true,
    this.startDayOfWeek = 1,
    this.cellHeight,
    this.cellAspectRatio = 1.0,
  });

  @override
  State<LargeMonthHeatmapWidget> createState() => _LargeMonthHeatmapWidgetState();
}

class _LargeMonthHeatmapWidgetState extends State<LargeMonthHeatmapWidget> {
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    _displayedMonth = DateTime(widget.currentDateTime.year, widget.currentDateTime.month, 1);
  }

  @override
  void didUpdateWidget(covariant LargeMonthHeatmapWidget oldWidget) {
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

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _displayedMonth = DateTime(now.year, now.month, 1);
    });
    widget.onMonthChanged?.call(_displayedMonth);
    widget.onDateSelected?.call(now);
  }

  Color _getColor(double calories, HeatmapThemeColors colors) {
    if (calories > 0 && calories <= 1500) {
      final double alpha = (calories / 1500).clamp(0.2, 1.0);
      return colors.neutral.withValues(alpha: alpha);
    } else if (calories > 1500 && calories <= 1700) {
      final double alpha = (0.6 + ((calories - 1500) / 200) * 0.4).clamp(0.6, 1.0);
      return colors.transition.withValues(alpha: alpha);
    } else if (calories > 1700 && calories <= 2500) {
      final double alpha = (0.4 + ((calories - 1700) / 800) * 0.6).clamp(0.4, 1.0);
      return colors.optimal.withValues(alpha: alpha);
    } else if (calories > 2500) {
      final double alpha = (0.6 + ((calories - 2500) / 1000) * 0.4).clamp(0.6, 1.0);
      return colors.over.withValues(alpha: alpha);
    } else {
      return colors.empty;
    }
  }

  String _getCategoryName(double calories) {
    if (calories <= 0) return 'No entries';
    if (calories <= 1500) return 'Under (≤1500 kcal)';
    if (calories <= 1700) return 'Transition (1501-1700 kcal)';
    if (calories <= 2500) return 'Optimal (1701-2500 kcal)';
    return 'Over Target (>2500 kcal)';
  }

  List<_CalendarDayData> _buildCalendarDays() {
    final year = _displayedMonth.year;
    final month = _displayedMonth.month;

    final firstDayOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final daysInPrevMonth = DateTime(year, month, 0).day;

    int leadingEmptyCount;
    if (widget.startDayOfWeek == 7) {
      // Sunday-start
      leadingEmptyCount = firstDayOfMonth.weekday % 7;
    } else {
      // Monday-start
      leadingEmptyCount = firstDayOfMonth.weekday - 1;
    }

    final List<_CalendarDayData> days = [];

    // Previous Month Days
    for (int i = leadingEmptyCount - 1; i >= 0; i--) {
      final dayNum = daysInPrevMonth - i;
      final date = DateTime(year, month - 1, dayNum);
      days.add(_CalendarDayData(
        date: date,
        dayNumber: dayNum,
        isCurrentMonth: false,
      ));
    }

    // Current Month Days
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      days.add(_CalendarDayData(
        date: date,
        dayNumber: day,
        isCurrentMonth: true,
      ));
    }

    // Trailing Next Month Days to complete 7-column rows
    final totalCells = days.length;
    final targetTotalCells = ((totalCells + 6) ~/ 7) * 7;
    final trailingCount = targetTotalCells - totalCells;

    for (int day = 1; day <= trailingCount; day++) {
      final date = DateTime(year, month + 1, day);
      days.add(_CalendarDayData(
        date: date,
        dayNumber: day,
        isCurrentMonth: false,
      ));
    }

    return days;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final calendarDays = _buildCalendarDays();
    final now = DateTime.now();

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showControls) _buildHeader(theme),
          if (widget.showControls) const SizedBox(height: 12),
          _buildWeekdayHeaderRow(theme),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: calendarDays.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: widget.cellAspectRatio,
              mainAxisExtent: widget.cellHeight,
            ),
            itemBuilder: (context, index) {
              final dayData = calendarDays[index];
              final dateKey = DateTimeHelper.toHeatmapKey(dayData.date);
              final stats = widget.heatmapData[dateKey];
              final calories = stats?.calories ?? 0.0;
              final cellColor = _getColor(calories, context.heatmapColors);

              final isToday = DateTimeHelper.isSameDate(dayData.date, now);
              final isSelected = DateTimeHelper.isSameDate(dayData.date, widget.currentDateTime);

              return _LargeHeatmapCell(
                dayData: dayData,
                calories: calories,
                color: cellColor,
                isToday: isToday,
                isSelected: isSelected,
                categoryName: _getCategoryName(calories),
                onTap: () {
                  if (widget.onDateSelected != null) {
                    widget.onDateSelected!(dayData.date);
                  }
                  if (!dayData.isCurrentMonth) {
                    setState(() {
                      _displayedMonth = DateTime(dayData.date.year, dayData.date.month, 1);
                    });
                    widget.onMonthChanged?.call(_displayedMonth);
                  }
                },
              );
            },
          ),
          if (widget.showLegend) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
            const SizedBox(height: 10),
            _buildLegend(theme, context.heatmapColors),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    final monthYearText = '${DateTimeHelper.getMonthName(_displayedMonth)} ${_displayedMonth.year}';

    return Row(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_view_month_rounded,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              monthYearText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
        const Spacer(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // InkWell(
            //   onTap: _goToToday,
            //   borderRadius: BorderRadius.circular(8),
            //   child: Container(
            //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            //     decoration: BoxDecoration(
            //       color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.6),
            //       borderRadius: BorderRadius.circular(8),
            //     ),
            //     child: Row(
            //       children: [
            //
            //         Icon(Icons.bookmark_border,size: 14,),
            //         SizedBox(width: 8,),
            //         Text(
            //           'Today',
            //           style: theme.textTheme.labelSmall?.copyWith(
            //             fontSize: 11,
            //             fontWeight: FontWeight.w600,
            //             color: theme.colorScheme.onSecondaryContainer,
            //           ),
            //         ),
            //       ],
            //     ),
            //   ),
            // ),
            // const SizedBox(width: 6),
            InkWell(
              onTap: () => _changeMonth(-1),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.chevron_left_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: () => _changeMonth(1),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.chevron_right_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeekdayHeaderRow(ThemeData theme) {
    final List<String> weekdays = widget.startDayOfWeek == 7
        ? const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
        : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Row(
      children: weekdays.map((day) {
        return Expanded(
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              day,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
                fontSize: 11,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLegend(ThemeData theme, HeatmapThemeColors colors) {
    final legendItems = [
      _LegendItem(label: '0', color: colors.empty, isBordered: true),
      _LegendItem(label: '≤1.5k', color: colors.neutral),
      _LegendItem(label: '1.5-1.7k', color: colors.transition),
      _LegendItem(label: '1.7-2.5k', color: colors.optimal),
      _LegendItem(label: '>2.5k', color: colors.over),
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'Legend:',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
            fontSize: 10,
          ),
        ),
        ...legendItems.map((item) {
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
                  fontSize: 9.5,
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}

class _CalendarDayData {
  final DateTime date;
  final int dayNumber;
  final bool isCurrentMonth;

  const _CalendarDayData({
    required this.date,
    required this.dayNumber,
    required this.isCurrentMonth,
  });
}

class _LegendItem {
  final String label;
  final Color color;
  final bool isBordered;

  const _LegendItem({
    required this.label,
    required this.color,
    this.isBordered = false,
  });
}

class _LargeHeatmapCell extends StatelessWidget {
  final _CalendarDayData dayData;
  final double calories;
  final Color color;
  final bool isToday;
  final bool isSelected;
  final String categoryName;
  final VoidCallback onTap;

  const _LargeHeatmapCell({
    required this.dayData,
    required this.calories,
    required this.color,
    required this.isToday,
    required this.isSelected,
    required this.categoryName,
    required this.onTap,
  });

  String _formatCalorieText(double cal) {
    if (cal <= 0) return '';
    final int rounded = cal.round();
    if (rounded >= 10000) {
      return '${(rounded / 1000).toStringAsFixed(1)}k';
    }
    final str = rounded.toString();
    final regExp = RegExp(r'\B(?=(\d{3})+(?!\d))');
    return str.replaceAll(regExp, ',');
  }

  Color _getContrastTextColor(Color bgColor, BuildContext context) {
    if (bgColor == context.heatmapColors.empty || color.a < 0.15) {
      return dayData.isCurrentMonth
          ? Theme.of(context).colorScheme.onSurface
          : Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.35);
    }
    final double luminance = bgColor.computeLuminance();
    return luminance > 0.45 ? Colors.black87 : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = _getContrastTextColor(color, context);
    final formattedDateStr = DateTimeHelper.toDDMMYYYY(dayData.date);
    final calorieText = _formatCalorieText(calories);

    final tooltipMessage = calories > 0
        ? '$formattedDateStr\n${calories.round()} kcal · $categoryName'
        : '$formattedDateStr\nNo logged entries';

    final effectiveBgColor = dayData.isCurrentMonth
        ? color
        : color == context.heatmapColors.empty
            ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.2)
            : color.withValues(alpha: 0.3);

    return Tooltip(
      message: tooltipMessage,
      waitDuration: const Duration(milliseconds: 300),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          hoverColor: theme.colorScheme.primary.withValues(alpha: 0.08),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
            decoration: BoxDecoration(
              color: effectiveBgColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary
                    : isToday
                        ? theme.colorScheme.primary.withValues(alpha: 0.6)
                        : theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
                width: isSelected ? 1.8 : (isToday ? 1.4 : 0.7),
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.22),
                        blurRadius: 5,
                        offset: const Offset(0, 1.5),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Container(
                    //   padding: isToday ? const EdgeInsets.symmetric(horizontal: 4, vertical: 1) : EdgeInsets.zero,
                    //   decoration: isToday
                    //       ? BoxDecoration(
                    //           color: theme.colorScheme.primary,
                    //           borderRadius: BorderRadius.circular(5),
                    //         )
                    //       : null,
                    //   child: Text(
                    //     '${dayData.dayNumber}',
                    //     style: theme.textTheme.labelSmall?.copyWith(
                    //       fontSize: 10,
                    //       fontWeight: isToday || isSelected ? FontWeight.w800 : FontWeight.w600,
                    //       color: isToday
                    //           ? theme.colorScheme.onPrimary
                    //           : dayData.isCurrentMonth
                    //               ? textColor
                    //               : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    //     ),
                    //   ),
                    // ),


                    if(!isToday)
                      Text(
                      '${dayData.dayNumber}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: dayData.isCurrentMonth
                            ? textColor
                            : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                      ),
                    ),
                    if (isToday && !isSelected)
                      Icon(Icons.bookmark_border, size: 18,)
                      // Container(
                      //   width: 4.5,
                      //   height: 4.5,
                      //   decoration: BoxDecoration(
                      //     color: theme.colorScheme.primary,
                      //     shape: BoxShape.circle,
                      //   ),
                      // ),
                  ],
                ),
                // if (calorieText.isNotEmpty)
                //   Align(
                //     alignment: Alignment.bottomRight,
                //     child: FittedBox(
                //       fit: BoxFit.scaleDown,
                //       child: Text(
                //         '$calorieText kcal',
                //         style: TextStyle(
                //           fontSize: 9,
                //           fontWeight: FontWeight.w700,
                //           color: textColor,
                //           letterSpacing: -0.2,
                //         ),
                //       ),
                //     ),
                //   )
                // else
                //   const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
