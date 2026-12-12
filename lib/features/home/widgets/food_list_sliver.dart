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
              final canDelete = widget.viewModel.canDeleteItem(food);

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
                    (id, name, cal, measurementValue, measurementType, price, currency, description) =>
                        widget.viewModel.editFood(
                      food,
                      name,
                      cal,
                      measurementValue,
                      measurementType,
                      price,
                      currency,
                      description: description,
                    ),
                    initialDescription: food.description,
                  ),
                  onDelete: canDelete ? () => widget.viewModel.deleteFood(food) : null,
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
  final VoidCallback? onDelete;

  const _FoodCard({
    super.key,
    required this.food,
    required this.barColor,
    required this.onQuantityChange,
    required this.onEdit,
    required this.onDelete,
  });

  String _formatEquation({
    required double unitValue,
    required double count,
    required bool showMultiplier,
    String prefix = '',
    String suffix = '',
  }) {
    final unitStr = '$prefix${trimTrailingZero(unitValue)}$suffix';
    if (!showMultiplier) return unitStr;

    final countStr = trimTrailingZero(count);
    final totalStr = '$prefix${trimTrailingZero(unitValue * count)}$suffix';
    return '$unitStr x$countStr = $totalStr';
  }

  @override
  Widget build(BuildContext context) {
    final isDeleted = food.name == 'Deleted';
    final theme = Theme.of(context);
    final showMultiplier = food.count > 1;

    final description = food.description
        .replaceAll(RegExp(r'[\r\n]+'), ' ')
        .trim();
    final hasDescription = description.isNotEmpty;

    final hasCalories = food.calories > 0;
    final hasPrice = food.price > 0;
    final currencySymbol = food.currency.trim().isNotEmpty
        ? food.currency.trim()
        : FoodInputPreferences.defaultCurrencySymbol;

    final calText = hasCalories
        ? _formatEquation(
      unitValue: food.calories,
      count: food.count,
      showMultiplier: showMultiplier,
      suffix: ' kcal',
    )
        : null;

    final priceText = hasPrice
        ? _formatEquation(
      unitValue: food.price,
      count: food.count,
      showMultiplier: showMultiplier,
      prefix: currencySymbol,
    )
        : null;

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
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                              color: isDeleted
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.onSurface,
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
                    if (hasDescription) ...[
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.78),
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                    if (calText != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        calText,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                    if (priceText != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        priceText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: showMultiplier ? FontWeight.w500 : FontWeight.w400,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FoodQuantitySelector(
                initialValue: food.count,
                onChanged: (oldValue, newValue) => onQuantityChange(oldValue, newValue, food),
              ),
              const SizedBox(width: 2),
              EditDeleteOptionMenuWidget(
                onEdit: onEdit,
                onDelete: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
