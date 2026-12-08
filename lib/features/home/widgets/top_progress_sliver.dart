import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/date_time_helper.dart';
import '../models/food_stats.dart';
import '../viewmodel/home_view_model.dart';
import 'calorie_bar/calorie_bar_morph.dart';

class TopProgressSliver extends ConsumerWidget {
  final CalorieCounterViewModel viewModel;

  const TopProgressSliver({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateKey = DateTimeHelper.toIsoDateString(viewModel.pageDateTime);
    final config = ref.watch(calorieConfigForDateKeyProvider(dateKey));

    return StreamBuilder<FoodStats?>(
      stream: viewModel.watchCurrentDayDashboardFoodStats,
      builder: (context, snapshot) {
        final foodStats = snapshot.data ?? const FoodStats.empty();
        return SliverPersistentHeader(
          pinned: true,
          delegate: _TopProgressHeaderDelegate(
            foodStats: foodStats,
            config: config,
            minExtent: 100,
            maxExtent: 217,
          ),
        );
      },
    );
  }
}

class _TopProgressHeaderDelegate extends SliverPersistentHeaderDelegate {
  final FoodStats foodStats;
  final CalorieConfig config;

  @override
  final double minExtent;

  @override
  final double maxExtent;

  _TopProgressHeaderDelegate({
    required this.foodStats,
    required this.config,
    required this.minExtent,
    required this.maxExtent,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = Theme.of(context);
    final maxScroll = maxExtent - minExtent;
    final progressRatio = (shrinkOffset / maxScroll).clamp(0.0, 1.0);

    // Smooth progress-driven morphing between full arc (1.0) when top-expanded
    // and linear bar (0.0) when collapsed.
    final morphProgress = (1.0 - progressRatio).clamp(0.0, 1.0);
    final horizontalPadding = lerpDouble(12.0, 24.0, morphProgress)!;
    final verticalPadding = lerpDouble(6.0, 6.0, morphProgress)!;

    return SizedBox.expand(
      child: Material(
        color: theme.scaffoldBackgroundColor,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: CalorieBarMorphWidget(
            current: foodStats.calories,
            morphProgress: morphProgress,
            config: config,
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TopProgressHeaderDelegate oldDelegate) {
    return oldDelegate.foodStats.calories != foodStats.calories ||
        oldDelegate.config != config ||
        oldDelegate.minExtent != minExtent ||
        oldDelegate.maxExtent != maxExtent;
  }
}
