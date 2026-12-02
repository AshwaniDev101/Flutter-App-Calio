import 'package:flutter/material.dart';
import '../../../../models/food_stats.dart';
import '../../view_model.dart';
import '../calorie_bar/calorie_bar_linear.dart';
import '../calorie_bar/calorie_bar_rounded.dart';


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
            minExtent: 115,   // pinned height
            maxExtent: 220,   // expanded height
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
    final isPinned = shrinkOffset > (maxExtent - minExtent) * 0.6;
    final theme = Theme.of(context);

    return SizedBox.expand(
      child: Material(
        color: theme.scaffoldBackgroundColor,
        child: isPinned
            ? _buildLinearProgress(context)
            : _buildExpandedProgress(context),
      ),
    );
  }

  Widget _buildLinearProgress(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: CalorieLinearProgressBarWidget(current: foodStats.calories),
    );
  }

  Widget _buildExpandedProgress(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0),
      child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 50),
            child: CalorieSemicircleProgressBarWidget(current: foodStats.calories),
          )),
    );
  }

  @override
  bool shouldRebuild(covariant _TopProgressHeaderDelegate oldDelegate) {
    return oldDelegate.foodStats.calories != foodStats.calories ||
           oldDelegate.minExtent != minExtent ||
           oldDelegate.maxExtent != maxExtent;
  }
}
