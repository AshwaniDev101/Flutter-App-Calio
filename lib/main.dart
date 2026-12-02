import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;

import 'core/theme/app_theme.dart';
import 'database/drift/consumed_diet_foods/consumed_diet_foods_dao.dart';
import 'database/drift/daily_food_stats/daily_food_stats_dao.dart';
import 'database/drift/global_diet_foods/global_diet_foods_dao.dart';
import 'database/repository/consumed_diet_food_repository.dart';
import 'database/repository/food_stats_history_repository.dart';
import 'database/repository/global_diet_food_repository.dart';
import 'features/calorie_counter/view/calorie_counter_page.dart';
import 'features/cloud_sync/data/cloud_sync_service.dart';
import 'features/user_history/viewmodel/user_history_view_model.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    const ProviderScope(
      child: _AppWithProviders(),
    ),
  );
}

class _AppWithProviders extends ConsumerStatefulWidget {
  const _AppWithProviders();

  @override
  ConsumerState<_AppWithProviders> createState() => _AppWithProvidersState();
}

class _AppWithProvidersState extends ConsumerState<_AppWithProviders> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final globalDao = ref.read(globalDietFoodsDaoProvider);
      final consumedDao = ref.read(consumedDietFoodsDaoProvider);
      final statsDao = ref.read(dailyFoodStatsDaoProvider);

      GlobalDietFoodRepository.instance.attachDao(globalDao);
      ConsumedDietFoodRepository.instance.attachDao(consumedDao);
      FoodStatsHistoryRepository.instance.attachDao(statsDao);

      ref.read(cloudSyncServiceProvider).start();
    });
  }

  @override
  Widget build(BuildContext context) {
    return provider.MultiProvider(
      providers: [
        provider.ChangeNotifierProvider(
          create: (_) => CalorieHistoryViewModel(pageDateTime: DateTime.now()),
        ),
      ],
      child: const MyApp(),
    );
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTheme = ref.watch(themeProvider);

    return MaterialApp(
      title: 'Calio Counter',
      debugShowCheckedModeBanner: false,
      theme: Themes.getThemeData(activeTheme),
      home: CalorieCounterPage(pageDateTime: DateTime.now()),
    );
  }
}
