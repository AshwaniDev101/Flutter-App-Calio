import 'package:flutter/material.dart';
import '../viewmodel/home_view_model.dart';

class ActiveSortBarSliver extends StatelessWidget {
  final CalorieCounterViewModel viewModel;

  const ActiveSortBarSliver({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SliverToBoxAdapter(
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final sortText = viewModel.activeSortText; // "Sort by name"
          final isAscending = viewModel.isAscending;
          final iconData = isAscending
              ? Icons.arrow_upward_rounded
              : Icons.arrow_downward_rounded;

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => viewModel.toggleSortDirection(),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          sortText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          iconData,
                          size: 14,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
