import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' as riverpod;
import 'package:provider/provider.dart';

import '../../../../core/config/calorie_config.dart';
import '../../../../core/helpers/date_navigation_helper.dart';
import '../../../../core/helpers/date_time_helper.dart';
import '../../../../core/models/food_stats.dart';
import '../../../../core/utils/logger.dart';
import '../../../../shared/auth/google_auth_profile_badge.dart';
import '../../../../shared/calorie_bar/calorie_bar_rounded.dart';
import '../../../../shared/heatmaps/compact_heatmap_widget.dart';
import '../../../settings/view/calorie_configure_page.dart';
import '../../../settings/view/settings_page.dart';
import '../../../user_history/view/calorie_history_page.dart';
import '../../../user_history/viewmodel/user_history_view_model.dart';
import '../../view/add_edit_dialog.dart';
import '../../viewmodel/food_manager.dart';
import '../../viewmodel/home_view_model.dart';
import '../../widgets/header/calorie_appbar_title.dart';
import '../../widgets/header/lifestyle_badge.dart';
import '../../widgets/food_list/food_list_sliver.dart';
import '../../widgets/search_sort/active_sort_bar_sliver.dart';
import '../../widgets/search_sort/search_bar_sliver.dart';
import 'layout_config.dart';

class DesktopHomeLayout extends StatelessWidget {
  final CalorieCounterViewModel vm;
  final Map<String, FoodStats> heatmapData;

  const DesktopHomeLayout({
    super.key,
    required this.vm,
    required this.heatmapData,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: HomeLayoutConfig.maxDesktopContentWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompactDesktop = HomeLayoutConfig.isCompactDesktopWidth(constraints.maxWidth);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTopBar(context, theme),
                      const SizedBox(height: 20),
                      Expanded(
                        child: isCompactDesktop
                            ? _buildCompactStackedBody(context, theme)
                            : _buildWideSplitBody(context, theme),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWideSplitBody(BuildContext context, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: HomeLayoutConfig.desktopLeftPaneWidth,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              children: [
                _buildCalorieSummaryCard(context, theme),
                const SizedBox(height: 16),
                _buildHeatmapSection(context, theme, isCompact: false),
              ],
            ),
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: _buildFoodLogPane(context, theme),
        ),
      ],
    );
  }

  Widget _buildCompactStackedBody(BuildContext context, ThemeData theme) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          _buildCalorieSummaryCard(context, theme),
          const SizedBox(height: 16),
          _buildHeatmapSection(context, theme, isCompact: true),
          const SizedBox(height: 20),
          SizedBox(
            height: HomeLayoutConfig.compactFoodLogPaneHeight,
            child: _buildFoodLogPane(context, theme),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, ThemeData theme) {
    final isToday = DateTimeHelper.isSameDate(vm.pageDateTime, DateTime.now());
    final isHistorical = !isToday || vm.isOldPage;

    if (isHistorical) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.tertiary.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Back',
                  style: IconButton.styleFrom(
                    backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.7),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                CalorieAppBarTitle(
                  date: vm.pageDateTime,
                  onDateSelected: (date) => navigateToDateLog(context, date),
                ),
              ],
            ),
            // Row(
            //   children: [
            //     // Container(
            //     //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            //     //   decoration: BoxDecoration(
            //     //     color: theme.colorScheme.tertiaryContainer,
            //     //     borderRadius: BorderRadius.circular(20),
            //     //     border: Border.all(
            //     //       color: theme.colorScheme.tertiary.withValues(alpha: 0.5),
            //     //     ),
            //     //   ),
            //     //   child: Row(
            //     //     mainAxisSize: MainAxisSize.min,
            //     //     children: [
            //     //       Icon(
            //     //         Icons.history_rounded,
            //     //         size: 16,
            //     //         color: theme.colorScheme.onTertiaryContainer,
            //     //       ),
            //     //       const SizedBox(width: 6),
            //     //       Text(
            //     //         'Historical Log',
            //     //         style: TextStyle(
            //     //           fontSize: 12,
            //     //           fontWeight: FontWeight.bold,
            //     //           color: theme.colorScheme.onTertiaryContainer,
            //     //         ),
            //     //       ),
            //     //     ],
            //     //   ),
            //     // ),
            //     // const SizedBox(width: 12),
            //     // FilledButton.tonalIcon(
            //     //   onPressed: () => Navigator.maybePop(context),
            //     //   icon: const Icon(Icons.check_rounded, size: 18),
            //     //   label: const Text('Done'),
            //     //   style: FilledButton.styleFrom(
            //     //     padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            //     //     shape: RoundedRectangleBorder(
            //     //       borderRadius: BorderRadius.circular(12),
            //     //     ),
            //     //   ),
            //     // ),
            //   ],
            // ),
          ],
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        CalorieAppBarTitle(
          date: vm.pageDateTime,
          onDateSelected: (date) => navigateToDateLog(context, date),
        ),
        Row(
          children: [
            const GoogleAuthProfileBadge(),
            const SizedBox(width: 10),
            TextButton.icon(
              onPressed: () {
                AppLogger.d('DesktopHomeLayout: Navigating to CalorieHistoryPage');
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    settings: const RouteSettings(name: 'CalorieHistoryPage'),
                    builder: (_) => ChangeNotifierProvider(
                      create: (_) => CalorieHistoryViewModel(
                        pageDateTime: vm.pageDateTime,
                      ),
                      child: const CalorieHistoryPage(),
                    ),
                  ),
                );
              },
              icon: Icon(Icons.history_rounded, size: 18, color: theme.colorScheme.onSurface),
              label: Text(
                'History',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.7),
                foregroundColor: theme.colorScheme.onSurface,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                minimumSize: const Size(0, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(Icons.settings_outlined, size: 20, color: theme.colorScheme.onSurface),
              tooltip: 'Settings',
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.7),
                foregroundColor: theme.colorScheme.onSurface,
                minimumSize: const Size(36, 36),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsPage()),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCalorieSummaryCard(BuildContext context, ThemeData theme) {
    return riverpod.Consumer(
      builder: (context, ref, _) {
        final dateKey = DateTimeHelper.toIsoDateString(vm.pageDateTime);
        final config = ref.watch(calorieConfigForDateKeyProvider(dateKey));
        final lifestyleLabel = ref.watch(lifestyleLabelProvider);

        return StreamBuilder<FoodStats?>(
          stream: vm.watchCurrentDayDashboardFoodStats,
          builder: (context, snapshot) {
            final foodStats = snapshot.data ?? const FoodStats.empty();
            final currentCal = foodStats.calories;

            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(HomeLayoutConfig.cardBorderRadius),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Daily Intake',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('desktop_calorie_configure_button'),
                        icon: const Icon(Icons.settings_outlined, size: 20),
                        tooltip: 'Calorie Configure',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CalorieConfigurePage(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  CalorieSemicircleProgressBarWidget(
                    current: currentCal,
                    config: config,
                    size: HomeLayoutConfig.desktopCalorieDialSize,
                    isWideLayout: true,
                  ),
                  const SizedBox(height: 12),
                  LifestyleBadge(
                    lifestyleLabel: lifestyleLabel,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CalorieConfigurePage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHeatmapSection(BuildContext context, ThemeData theme, {bool isCompact = false}) {


    // return MonthHeatmapWidget(
    //   currentDateTime: vm.pageDateTime,
    //   heatmapData: heatmapData,
    // );
    if (isCompact) {
      return CompactMonthHeatmap(
        currentDateTime: vm.pageDateTime,
        heatmapData: heatmapData,
        onDateSelected: (date) => navigateToDateLog(context, date),
      );
    }

    return CompactMonthHeatmap(
      currentDateTime: vm.pageDateTime,
      heatmapData: heatmapData,
      onDateSelected: (date) => navigateToDateLog(context, date),
    );


  }

  Widget _buildFoodLogPane(BuildContext context, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(HomeLayoutConfig.cardBorderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StreamBuilder<List<FoodItemDisplay>>(
                  stream: vm.watchMergedFoodList,
                  builder: (context, snapshot) {
                    final foods = snapshot.data;
                    final label = foods == null ? 'Food List' : 'Food List (${foods.length})';
                    return Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    MySearchBarSliver(viewModel: vm),
                    ActiveSortBarSliver(viewModel: vm),
                    const SliverPadding(padding: EdgeInsets.only(top: 4)),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: FoodListSliver(
                        viewModel: vm,
                        historyViewModel: context.read<CalorieHistoryViewModel>(),
                      ),
                    ),
                    const SliverPadding(padding: EdgeInsets.only(bottom: 96)),
                  ],
                ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: FloatingActionButton(
                    heroTag: 'desktop_add_food_fab',
                    onPressed: () {
                      DietFoodDialog.add(
                        context,
                        (id, name, cal, measurementValue, measurementType, price, currency, description) =>
                            vm.addFood(id, name, cal, measurementValue, measurementType, price, currency, description: description),
                      );
                    },
                    tooltip: 'Add food item',
                    child: const Icon(Icons.add_rounded),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
