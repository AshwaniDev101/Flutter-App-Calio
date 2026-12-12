import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/helpers/progress_visuals_helper.dart';
import '../../../../database/drift/local_database.dart';
import '../../../../database/shared_preference/food_input_preferences.dart';
import '../viewmodel/trash_view_model.dart';

class TrashPage extends ConsumerWidget {
  const TrashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final trashState = ref.watch(trashViewModelProvider);
    final trashViewModel = ref.read(trashViewModelProvider.notifier);
    final trashAsync = ref.watch(trashFoodsStreamProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          trashState.isSelectMode
              ? '${trashState.selectedFoodIds.length} Selected'
              : 'Trash',
        ),
        centerTitle: true,
        leading: trashState.isSelectMode
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => trashViewModel.clearSelection(),
              )
            : null,
        actions: [
          trashAsync.maybeWhen(
            data: (trashedFoods) {
              if (trashedFoods.isEmpty) return const SizedBox.shrink();

              if (trashState.isSelectMode) {
                final isAllSelected =
                    trashedFoods.isNotEmpty && trashState.selectedFoodIds.length == trashedFoods.length;
                return IconButton(
                  tooltip: isAllSelected ? 'Deselect All' : 'Select All',
                  icon: Icon(isAllSelected ? Icons.deselect_rounded : Icons.select_all_rounded),
                  onPressed: () => trashViewModel.toggleSelectAll(trashedFoods),
                );
              }

              return PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (value) async {
                  if (value == 'empty') {
                    _showEmptyTrashDialog(context, ref);
                  } else if (value == 'select') {
                    trashViewModel.enableSelectMode();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'select',
                    child: Row(
                      children: [
                        Icon(Icons.checklist_rounded, size: 20),
                        SizedBox(width: 8),
                        Text('Select items'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'empty',
                    child: Row(
                      children: [
                        Icon(Icons.delete_sweep_rounded, size: 20, color: theme.colorScheme.error),
                        const SizedBox(width: 8),
                        Text(
                          'Empty Trash',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: trashAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text('Error loading trash: $err', style: TextStyle(color: theme.colorScheme.error)),
        ),
        data: (trashedFoods) {
          if (trashedFoods.isEmpty) {
            return _buildEmptyState(context);
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: trashedFoods.length,
            itemBuilder: (context, index) {
              final food = trashedFoods[index];
              final isSelected = trashState.selectedFoodIds.contains(food.uuid);

              return _TrashItemCard(
                food: food,
                isSelected: isSelected,
                isSelectMode: trashState.isSelectMode,
                onTap: () {
                  if (trashState.isSelectMode) {
                    trashViewModel.toggleFoodSelection(food.uuid);
                  }
                },
                onLongPress: () {
                  if (!trashState.isSelectMode) {
                    trashViewModel.toggleFoodSelection(food.uuid);
                  }
                },
                onRestore: () async {
                  await trashViewModel.restoreItems(foodUuids: [food.uuid]);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Restored '${food.name}'")),
                    );
                  }
                },
                onDeleteForever: () => _showDeleteForeverDialog(context, ref, [food.uuid], food.name),
              );
            },
          );
        },
      ),
      bottomNavigationBar: trashState.isSelectMode && trashState.selectedFoodIds.isNotEmpty
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.restore_from_trash_rounded),
                        label: const Text('Restore'),
                        onPressed: () async {
                          final count = await trashViewModel.restoreItems();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Restored $count item(s)')),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.error,
                          foregroundColor: theme.colorScheme.onError,
                        ),
                        icon: const Icon(Icons.delete_forever_rounded),
                        label: const Text('Delete Forever'),
                        onPressed: () => _showDeleteForeverDialog(
                          context,
                          ref,
                          trashState.selectedFoodIds.toList(),
                          null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.delete_outline_rounded,
            size: 80,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 16),
          Text(
            'Trash is Empty',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Items you delete will appear here before being permanently removed.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEmptyTrashDialog(BuildContext context, WidgetRef ref) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Empty Trash?'),
        content: const Text(
          'All items in trash will be permanently deleted. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Empty Trash'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(trashViewModelProvider.notifier).emptyTrash();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trash emptied')),
        );
      }
    }
  }

  Future<void> _showDeleteForeverDialog(
    BuildContext context,
    WidgetRef ref,
    List<String> uuids,
    String? singleName,
  ) async {
    final theme = Theme.of(context);
    final count = uuids.length;
    final message = singleName != null
        ? "Permanently delete '$singleName'?"
        : "Permanently delete $count selected item(s)?";

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Permanently?'),
        content: Text('$message This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(trashViewModelProvider.notifier).deleteItemsForever(foodUuids: uuids);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Permanently deleted $count item(s)')),
        );
      }
    }
  }
}

class _TrashItemCard extends StatelessWidget {
  final DepositoryFood food;
  final bool isSelected;
  final bool isSelectMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  const _TrashItemCard({
    required this.food,
    required this.isSelected,
    required this.isSelectMode,
    required this.onTap,
    required this.onLongPress,
    required this.onRestore,
    required this.onDeleteForever,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final deletedDateStr = food.deletedAt != null
        ? DateFormat('MMM d, yyyy • h:mm a').format(food.deletedAt!.toLocal())
        : null;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (isSelectMode)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => onTap(),
                  ),
                ),
              CircleAvatar(
                backgroundColor: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
                child: Icon(
                  Icons.restaurant_rounded,
                  color: theme.colorScheme.error,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    if (food.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        food.description.replaceAll(RegExp(r'[\r\n]+'), ' ').trim(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.78),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      '${food.calories.toStringAsFixed(1)} kcal'
                      ' • ${FoodInputPreferences.formatMeasurement(food.measurementValue.toStringAsFixed(1), food.measurementType)}'
                      '${food.price > 0 ? ' • ${food.currency}${trimTrailingZero(food.price)}' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (deletedDateStr != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Deleted: $deletedDateStr',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!isSelectMode)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Restore',
                      icon: Icon(Icons.restore_from_trash_rounded, color: theme.colorScheme.primary),
                      onPressed: onRestore,
                    ),
                    IconButton(
                      tooltip: 'Delete Forever',
                      icon: Icon(Icons.delete_forever_rounded, color: theme.colorScheme.error),
                      onPressed: onDeleteForever,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
