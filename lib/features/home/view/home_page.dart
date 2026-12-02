import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/month_heatmap_widget.dart';
import '../../settings/view/settings_page.dart';
import '../../user_history/view/calorie_history_page.dart';
import '../../user_history/viewmodel/user_history_view_model.dart';
import '../models/food_stats.dart';
import '../viewmodel/home_view_model.dart';
import '../widgets/calorie_appbar_title.dart';
import '../widgets/calorie_bar/calorie_bar_rounded.dart';
import '../widgets/calorie_counter_sliver_app_bar.dart';
import '../widgets/food_list_sliver.dart';
import '../widgets/search_bar_sliver.dart';
import '../widgets/top_progress_sliver.dart';

class HomePanel extends StatelessWidget {
  final DateTime pageDateTime;
  final bool isOldPage;

  const HomePanel({
    super.key,
    required this.pageDateTime,
    this.isOldPage = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CalorieCounterViewModel(
        pageDateTime: pageDateTime,
        isOldPage: isOldPage,
      ),
      child: const _CalorieCounterPageBody(),
    );
  }
}

class _CalorieCounterPageBody extends StatelessWidget {
  const _CalorieCounterPageBody();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<CalorieCounterViewModel>();

    final heatmapData = context.select<CalorieHistoryViewModel, Map<String, FoodStats>>(
      (historyVm) => historyVm.heatmap,
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 900;
              if (isWide) {
                return _buildWideLayout(context, vm, heatmapData);
              } else {
                return _buildMobileLayout(context, vm, heatmapData);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    CalorieCounterViewModel vm,
    Map<String, FoodStats> heatmap
  ) {
    return CustomScrollView(
      slivers: [
        CalorieCounterSliverAppBar(viewModel: vm),
        TopProgressSliver(viewModel: vm),
        SliverToBoxAdapter(
          child: MonthHeatmapWidget(
            currentDateTime: vm.pageDateTime,
            heatmapData: heatmap,
          ),
        ),
        MySearchBarSliver(viewModel: vm),
        FoodListSliver(
          viewModel: vm,
          historyViewModel: context.read<CalorieHistoryViewModel>(),
        ),
      ],
    );
  }

  Widget _buildWideLayout(
    BuildContext context,
    CalorieCounterViewModel vm,
    Map<String, FoodStats> heatmap
  ) {
    final theme = Theme.of(context);
    return Column(
      children: [
        AppBar(
          backgroundColor: theme.appBarTheme.backgroundColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: CalorieAppBarTitle(
            date: vm.pageDateTime,
            onDateSelected: vm.updatePageDateTime
          ),
          actions: vm.isOldPage ? [] : [
            IconButton(
              icon: Icon(Icons.settings_outlined, color: theme.colorScheme.onSurface),
              tooltip: 'Settings',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsPage()),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CalorieHistoryPage()),
                  );
                },
                icon: Icon(Icons.calendar_month_rounded, color: theme.colorScheme.onSurface),
                label: Text('History', style: TextStyle(color: theme.colorScheme.onSurface)),
              ),
            )
          ],
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      StreamBuilder<FoodStats?>(
                        stream: vm.watchCurrentDayDashboardFoodStats,
                        builder: (context, snapshot) {
                          final foodStats = snapshot.data ?? FoodStats.empty();
                          return CalorieSemicircleProgressBarWidget(
                            current: foodStats.calories,
                            size: 240,
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      MonthHeatmapWidget(
                        currentDateTime: vm.pageDateTime,
                        heatmapData: heatmap,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: CustomScrollView(
                  slivers: [
                    MySearchBarSliver(viewModel: vm),
                    FoodListSliver(
                      viewModel: vm,
                      historyViewModel: context.read<CalorieHistoryViewModel>()
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
