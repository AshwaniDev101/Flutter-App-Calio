import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/logger.dart';
import '../../home/view/home_page.dart';
import '../../settings/view/settings_page.dart';
import '../viewmodel/user_history_view_model.dart';
import '../widgets/history_listview.dart';
import '../widgets/weekly_list_widget.dart';

class CalorieHistoryPage extends StatelessWidget {
  const CalorieHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CalorieHistoryViewModel(pageDateTime: DateTime.now()),
      child: const _CalorieHistoryPageBody(),
    );
  }
}

class _CalorieHistoryPageBody extends StatelessWidget {
  const _CalorieHistoryPageBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalorieHistoryViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Calorie History',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        backgroundColor: theme.appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: theme.colorScheme.onSurface),
            onSelected: (value) {
              switch (value) {
                case 'theme':
                case 'settings':
                  AppLogger.d('CalorieHistoryPage: Navigating to SettingsPage');
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  );
                  break;
                case 'monthly_stats':
                  AppLogger.d('CalorieHistoryPage: Monthly stats option selected');
                  break;
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: 'theme',
                child: Row(
                  children: [
                    Icon(Icons.palette_outlined, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Text('Theme', style: TextStyle(color: theme.colorScheme.onSurface)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'monthly_stats',
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Text('Monthly Stats', style: TextStyle(color: theme.colorScheme.onSurface)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Text('Settings', style: TextStyle(color: theme.colorScheme.onSurface)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: vm.yearStatsList.isEmpty
                ? const Center(child: Text('No data found'))
                : Column(
                    children: [
                      WeeklyListWidget(
                        weekStatsList: vm.weeklyStatsList,
                      ),
                      Expanded(
                        child: CalorieHistoryListview(
                          pageDateTime: vm.pageDateTime,
                          monthStats: vm.yearStatsList,
                          onEdit: (DateTime cardDateTime) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => HomePanel(pageDateTime: cardDateTime, isOldPage: true),
                              ),
                            );
                          },
                          onDelete: (DateTime cardDateTime) {
                            vm.onDelete(cardDateTime);
                          },
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
