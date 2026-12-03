import 'package:flutter/material.dart';

import '../models/food_stats.dart';
import '../viewmodel/home_view_model.dart';
import 'calorie_bar/calorie_bar_morph.dart';

class TopProgressSliver extends StatelessWidget {
  final CalorieCounterViewModel viewModel;

  const TopProgressSliver({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<FoodStats?>(
      stream: viewModel.watchCurrentDayDashboardFoodStats,
      builder: (context, snapshot) {
        final foodStats = snapshot.data ?? const FoodStats.empty();
        return SliverPersistentHeader(
          pinned: true,
          delegate: _TopProgressHeaderDelegate(
            foodStats: foodStats,
            minExtent: 92,
            maxExtent: 215,
          ),
        );
      },
    );
  }
}

class _TopProgressHeaderDelegate extends SliverPersistentHeaderDelegate {
  final FoodStats foodStats;

  @override
  final double minExtent;

  @override
  final double maxExtent;

  _TopProgressHeaderDelegate({
    required this.foodStats,
    required this.minExtent,
    required this.maxExtent,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = Theme.of(context);
    final maxScroll = maxExtent - minExtent;
    final progressRatio = (shrinkOffset / maxScroll).clamp(0.0, 1.0);

    // Snap to full arc when near top, snap to line when collapsed
    final isRounded = progressRatio < 0.45;

    return SizedBox.expand(
      child: Material(
        color: theme.scaffoldBackgroundColor,
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: isRounded ? 24.0 : 12.0,
            vertical: 4.0,
          ),
          child: CalorieBarTransition(
            current: foodStats.calories,
            isRounded: isRounded,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOutCubic,
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TopProgressHeaderDelegate oldDelegate) {
    return oldDelegate.foodStats.calories != foodStats.calories ||
        oldDelegate.minExtent != minExtent ||
        oldDelegate.maxExtent != maxExtent;
  }
}
