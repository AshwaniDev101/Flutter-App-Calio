import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../settings/view/settings_page.dart';
import '../../user_history/view/calorie_history_page.dart';
import '../../user_history/viewmodel/user_history_view_model.dart';
import '../viewmodel/home_view_model.dart';
import 'calorie_appbar_title.dart';

class CalorieCounterSliverAppBar extends StatelessWidget {
  final CalorieCounterViewModel viewModel;

  const CalorieCounterSliverAppBar({required this.viewModel, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SliverAppBar(
      floating: true,
      snap: true,
      pinned: false,
      backgroundColor: theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      title: CalorieAppBarTitle(date: viewModel.pageDateTime, onDateSelected: viewModel.updatePageDateTime),
      actions: viewModel.isOldPage
          ? []
          : [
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
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                child: InkWell(
                  onTap: () => _openHistory(context, viewModel),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month_rounded, color: theme.colorScheme.onSurface, size: 22),
                      const SizedBox(width: 6),
                      Text('History', style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
            ],
    );
  }

  void _openHistory(BuildContext context, CalorieCounterViewModel vm) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => CalorieHistoryViewModel(pageDateTime: vm.pageDateTime),
          child: const CalorieHistoryPage(),
        ),
      ),
    );
  }
}
