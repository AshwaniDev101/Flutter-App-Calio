import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/logger.dart';
import '../../../shared/widgets/year_calendar_heatmap.dart';
import '../../home/view/home_page.dart';
import '../../settings/view/settings_page.dart';
import '../viewmodel/user_history_view_model.dart';
import '../widgets/month_accordion_card.dart';

enum HistoryViewMode { list, heatmap }

class CalorieHistoryPage extends StatelessWidget {
  const CalorieHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Reuses the root CalorieHistoryViewModel initialized at app startup in main.dart
    return const _CalorieHistoryPageBody();
  }
}

class _CalorieHistoryPageBody extends StatefulWidget {
  const _CalorieHistoryPageBody();

  @override
  State<_CalorieHistoryPageBody> createState() => _CalorieHistoryPageBodyState();
}

class _CalorieHistoryPageBodyState extends State<_CalorieHistoryPageBody> {
  HistoryViewMode _viewMode = HistoryViewMode.list;
  bool _isTransitionReady = false;

  @override
  void initState() {
    super.initState();
    // Defer heavy widget tree layout until navigation route transition completes (150ms)
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          _isTransitionReady = true;
        });
      }
    });
  }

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
                // View Mode Switcher (Timeline View vs Heatmap View)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _viewMode = HistoryViewMode.list),
                            borderRadius: BorderRadius.circular(10),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                color: _viewMode == HistoryViewMode.list
                                    ? theme.colorScheme.surface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: _viewMode == HistoryViewMode.list
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.06),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1),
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
                                    size: 18,
                                    color: _viewMode == HistoryViewMode.list
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Timeline View',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: _viewMode == HistoryViewMode.list
                                          ? FontWeight.bold
                                          : FontWeight.w500,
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
                          child: InkWell(
                            onTap: () => setState(() => _viewMode = HistoryViewMode.heatmap),
                            borderRadius: BorderRadius.circular(10),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                color: _viewMode == HistoryViewMode.heatmap
                                    ? theme.colorScheme.surface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: _viewMode == HistoryViewMode.heatmap
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.06),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1),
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
                                    size: 18,
                                    color: _viewMode == HistoryViewMode.heatmap
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Heatmap View',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: _viewMode == HistoryViewMode.heatmap
                                          ? FontWeight.bold
                                          : FontWeight.w500,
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
                ),

                // Main Content Body based on selected view mode
                Expanded(
                  child: !_isTransitionReady
                      ? const Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                        )
                      : _viewMode == HistoryViewMode.heatmap
                          ? SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              physics: const BouncingScrollPhysics(),
                              child: YearCalendarHeatmap(
                                initialYear: vm.pageDateTime.year,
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
                          : vm.monthlyStatsList.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(32.0),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.history_rounded,
                                          size: 48,
                                          color: theme.colorScheme.primary.withValues(alpha: 0.6),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'No History Entries Found',
                                          style: theme.textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Start logging daily meals to view your monthly history.',
                                          style: theme.textTheme.bodyMedium?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  physics: const BouncingScrollPhysics(),
                                  padding: const EdgeInsets.only(top: 4, bottom: 20),
                                  itemCount: vm.monthlyStatsList.length,
                                  itemBuilder: (context, index) {
                                    final monthStats = vm.monthlyStatsList[index];
                                    final isExpanded = vm.isMonthExpanded(monthStats.year, monthStats.month);

                                    return MonthAccordionCard(
                                      monthStats: monthStats,
                                      isExpanded: isExpanded,
                                      onToggleExpansion: () {
                                        vm.toggleMonthExpansion(monthStats.year, monthStats.month);
                                      },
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
                                    );
                                  },
                                ),
                ),
              ],
            ),
          ),
        ),
      ),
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
