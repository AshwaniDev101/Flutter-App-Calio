import 'package:flutter/material.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/theme/dynamic_palette_colors.dart';
import '../../../database/shared_preference/food_input_preferences.dart';
import '../../../shared/menus/edit_delete_option_menu.dart';
import '../../../shared/widgets/food_quantity_selector.dart';
import '../../user_history/viewmodel/user_history_view_model.dart';
import '../view/add_edit_dialog.dart';
import '../viewmodel/home_view_model.dart';
import '../viewmodel/food_manager.dart';

class FoodListSliver extends StatefulWidget {
  final CalorieCounterViewModel viewModel;
  final CalorieHistoryViewModel historyViewModel;

  const FoodListSliver({
    required this.viewModel,
    super.key,
    required this.historyViewModel,
  });

  @override
  State<FoodListSliver> createState() => _FoodListSliverState();
}

class _FoodListSliverState extends State<FoodListSliver> with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  DateTime? _lastDateTime;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, -0.03), // Subtle bob down from slightly above
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ),
    );

    _lastDateTime = widget.viewModel.pageDateTime;
    _animController.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant FoodListSliver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel.pageDateTime != _lastDateTime) {
      _lastDateTime = widget.viewModel.pageDateTime;
      _animController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<List<FoodItemDisplay>>(
      stream: widget.viewModel.watchMergedFoodList,
      builder: (context, snapshot) {
        final foods = snapshot.data ?? [];
        final filteredFoods = widget.viewModel.getFilteredAndSortedFoods(foods);
        final isQueryEmpty = widget.viewModel.searchQuery.trim().isEmpty;

        Widget contentSliver;

        if (filteredFoods.isEmpty) {
          contentSliver = SliverToBoxAdapter(
            child: SlideTransition(
              position: _slideAnimation,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.restaurant_rounded,
                      size: 40,
                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isQueryEmpty ? 'No food items in library' : 'No matching food items found',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isQueryEmpty
                          ? 'Tap "+" below to start adding food items.'
                          : 'Try searching for something else or tap "+" below to add it.',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        } else {
          contentSliver = SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final food = filteredFoods[index];
              final barColor = context.dynamicPaletteColors.colorAtIndex(index);

              return SlideTransition(
                position: _slideAnimation,
                child: _FoodCard(
                  key: ValueKey(food.id),
                  food: food,
                  barColor: barColor,
                  onQuantityChange: widget.viewModel.onQuantityChange,
                  onEdit: () => DietFoodDialog.edit(
                    context,
                    food.id,
                    food.name,
                    food.calories,
                    food.measurementValue,
                    food.measurementType,
                    food.price,
                    food.currency,
                    (id, name, cal, measurementValue, measurementType, price, currency) =>
                        widget.viewModel.editFood(
                      id,
                      name,
                      cal,
                      measurementValue,
                      measurementType,
                      price,
                      currency,
                    ),
                  ),
                  onDelete: () => widget.viewModel.deleteFood(food.id),
                ),
              );
            }, childCount: filteredFoods.length),
          );
        }

        return SliverFadeTransition(
          opacity: _fadeAnimation,
          sliver: contentSliver,
        );
      },
    );
  }
}

class _FoodCard extends StatelessWidget {
  final FoodItemDisplay food;
  final Color barColor;
  final Function(double oldValue, double newValue, FoodItemDisplay item) onQuantityChange;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _FoodCard({
    super.key,
    required this.food,
    required this.barColor,
    required this.onQuantityChange,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDeleted = food.name == 'Deleted';
    final theme = Theme.of(context);
    final showMultiplier = food.count > 1;

    final calSubTitle = showMultiplier
        ? '${trimTrailingZero(food.calories)} kcal x${trimTrailingZero(food.count)} = ${trimTrailingZero(food.calories * food.count)} kcal'
        : '${trimTrailingZero(food.calories)} kcal';
    final currencySymbol = food.currency.trim().isNotEmpty
        ? food.currency.trim()
        : FoodInputPreferences.defaultCurrencySymbol;
    final pricePart = food.price > 0
        ? ' • $currencySymbol${trimTrailingZero(food.price)}'
        : '';
    final subTitle = '$calSubTitle$pricePart';

    return GestureDetector(
      onSecondaryTapDown: (details) => EditDeleteOptionMenuWidget.show(
        context: context,
        globalPosition: details.globalPosition,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
          boxShadow: [
            BoxShadow(
              offset: const Offset(0, 1),
              blurRadius: 4,
              color: Colors.black.withValues(alpha: 0.03),
            )
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 5,
                color: barColor,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: food.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                decoration: isDeleted ? TextDecoration.lineThrough : null,
                                color: isDeleted ? theme.colorScheme.error : theme.colorScheme.onSurface,
                              ),
                            ),
                            if (food.measurementValue > 0)
                              TextSpan(
                                text:
                                    ' (${FoodInputPreferences.formatMeasurement(trimTrailingZero(food.measurementValue), food.measurementType)})',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  decoration: isDeleted ? TextDecoration.lineThrough : null,
                                  color: isDeleted
                                      ? theme.colorScheme.error.withValues(alpha: 0.6)
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subTitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ),
              FoodQuantitySelector(
                initialValue: food.count,
                onChanged: (oldValue, newValue) => onQuantityChange(oldValue, newValue, food),
              ),
              const SizedBox(width: 2),
              EditDeleteOptionMenuWidget(
                onEdit: onEdit,
                onDelete: onDelete,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
