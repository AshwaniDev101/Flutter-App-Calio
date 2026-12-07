import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/logger.dart';
import '../../../shared/widgets/compact_heatmap_widget.dart';
import '../../home/view/home_page.dart';
import '../../settings/view/settings_page.dart';
import '../viewmodel/user_history_view_model.dart';
import '../widgets/history_listview.dart';
import '../widgets/weekly_list_widget.dart';

enum HistoryViewMode { list, heatmap }

class CalorieHistoryPage extends StatelessWidget {
  const CalorieHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CalorieHistoryViewModel(pageDateTime: DateTime.now()),
      child: const _CalorieHistoryPageBody(),
    );
  }
}

class _CalorieHistoryPageBody extends StatefulWidget {
  const _CalorieHistoryPageBody();

  @override
  State<_CalorieHistoryPageBody> createState() => _CalorieHistoryPageBodyState();
}

class _CalorieHistoryPageBodyState extends State<_CalorieHistoryPageBody> {
  HistoryViewMode _viewMode = HistoryViewMode.list;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalorieHistoryViewModel>();
    final theme = Theme.of(context);

    final totalDays = vm.yearStatsList.length;
    final totalCaloriesSum = vm.yearStatsList.fold<double>(
        0.0, (sum, item) => sum + item.totalCalories);
    final avgCalories = totalDays > 0 ? (totalCaloriesSum / totalDays).round() : 0;
    final maxCalories = totalDays > 0
        ? vm.yearStatsList.map((e) => e.totalCalories).reduce(max).round()
        : 0;
    final numberFormatter = NumberFormat('#,###');

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Calorie History',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: theme.appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: theme.colorScheme.onSurface),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (value) {
              switch (value) {
                case 'theme':
                case 'settings':
                  AppLogger.d('CalorieHistoryPage: Navigating to SettingsPage');
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  );
                  break;
                case 'monthly_stats':
                  _showMonthlyStatsBottomSheet(context, totalDays, avgCalories, maxCalories, totalCaloriesSum);
                  break;
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: 'monthly_stats',
                child: Row(
                  children: [
                    Icon(Icons.analytics_outlined, color: theme.colorScheme.primary, size: 20),
                    const SizedBox(width: 10),
                    Text('History Analytics', style: TextStyle(color: theme.colorScheme.onSurface)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined, color: theme.colorScheme.onSurfaceVariant, size: 20),
                    const SizedBox(width: 10),
                    Text('Settings', style: TextStyle(color: theme.colorScheme.onSurface)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              children: [
                // Summary Header Bar & View Switcher
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Column(
                    children: [
                      // Overview stat cards row
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildOverviewMetric(
                              theme,
                              label: 'Total Logs',
                              value: '$totalDays',
                              unit: 'days',
                              icon: Icons.calendar_month_rounded,
                              iconColor: theme.colorScheme.primary,
                            ),
                            Container(
                              height: 30,
                              width: 1,
                              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                            _buildOverviewMetric(
                              theme,
                              label: 'Daily Avg',
                              value: numberFormatter.format(avgCalories),
                              unit: 'kcal',
                              icon: Icons.local_fire_department_rounded,
                              iconColor: Colors.orange,
                            ),
                            Container(
                              height: 30,
                              width: 1,
                              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                            _buildOverviewMetric(
                              theme,
                              label: 'Peak Intake',
                              value: numberFormatter.format(maxCalories),
                              unit: 'kcal',
                              icon: Icons.trending_up_rounded,
                              iconColor: Colors.redAccent,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Segmented View Mode Switcher
                      Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.all(3),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _viewMode = HistoryViewMode.list),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: _viewMode == HistoryViewMode.list
                                        ? theme.colorScheme.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: _viewMode == HistoryViewMode.list
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.05),
                                              blurRadius: 4,
                                            )
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.view_list_rounded,
                                        size: 16,
                                        color: _viewMode == HistoryViewMode.list
                                            ? theme.colorScheme.primary
                                            : theme.colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Timeline View',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: _viewMode == HistoryViewMode.list
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: _viewMode == HistoryViewMode.list
                                              ? theme.colorScheme.onSurface
                                              : theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _viewMode = HistoryViewMode.heatmap),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: _viewMode == HistoryViewMode.heatmap
                                        ? theme.colorScheme.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: _viewMode == HistoryViewMode.heatmap
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.05),
                                              blurRadius: 4,
                                            )
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.grid_on_rounded,
                                        size: 16,
                                        color: _viewMode == HistoryViewMode.heatmap
                                            ? theme.colorScheme.primary
                                            : theme.colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Heatmap View',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: _viewMode == HistoryViewMode.heatmap
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: _viewMode == HistoryViewMode.heatmap
                                              ? theme.colorScheme.onSurface
                                              : theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Content Body based on selected view mode
                Expanded(
                  child: _viewMode == HistoryViewMode.heatmap
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          physics: const BouncingScrollPhysics(),
                          child: CompactMonthHeatmap(
                            currentDateTime: vm.pageDateTime,
                            heatmapData: vm.heatmap,
                            onDateSelected: (date) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => HomePanel(
                                    pageDateTime: date,
                                    isOldPage: true,
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                      : Column(
                          children: [
                            WeeklyListWidget(
                              weekStatsList: vm.weeklyStatsList,
                            ),
                            Expanded(
                              child: CalorieHistoryListview(
                                pageDateTime: vm.pageDateTime,
                                monthStats: vm.yearStatsList,
                                onEdit: (DateTime cardDateTime) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => HomePanel(
                                        pageDateTime: cardDateTime,
                                        isOldPage: true,
                                      ),
                                    ),
                                  );
                                },
                                onDelete: (DateTime cardDateTime) {
                                  vm.onDelete(cardDateTime);
                                },
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewMetric(
    ThemeData theme, {
    required String label,
    required String value,
    required String unit,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 2),
            Text(
              unit,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 9.5,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showMonthlyStatsBottomSheet(
    BuildContext context,
    int totalDays,
    int avgCalories,
    int maxCalories,
    double totalCaloriesSum,
  ) {
    final theme = Theme.of(context);
    final formatter = NumberFormat('#,###');

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: theme.colorScheme.surface,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.analytics_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Text(
                    'History Analytics',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildMetricTile(theme, 'Total Days Tracked', '$totalDays days', Icons.calendar_today_rounded),
              _buildMetricTile(theme, 'Total Calories Consumed', '${formatter.format(totalCaloriesSum.round())} kcal', Icons.local_fire_department_rounded),
              _buildMetricTile(theme, 'Daily Average', '${formatter.format(avgCalories)} kcal', Icons.bar_chart_rounded),
              _buildMetricTile(theme, 'Highest Single Day', '${formatter.format(maxCalories)} kcal', Icons.star_rounded),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricTile(ThemeData theme, String title, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Text(title, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const Spacer(),
          Text(value, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
