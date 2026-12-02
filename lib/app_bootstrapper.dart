import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/sync/sync_orchestrator.dart';
import 'core/utils/logger.dart';
import 'database/drift/consumed_diet_foods/consumed_diet_foods_dao.dart';
import 'database/drift/daily_food_stats/daily_food_stats_dao.dart';
import 'database/drift/global_diet_foods/global_diet_foods_dao.dart';
import 'database/repository/consumed_diet_food_repository.dart';
import 'database/repository/food_stats_history_repository.dart';
import 'database/repository/global_diet_food_repository.dart';
import 'features/home/viewmodel/food_manager.dart';
import 'firebase_options.dart';

class AppBootstrapper {
  static Future<UncontrolledProviderScope> initApp() async {
    WidgetsFlutterBinding.ensureInitialized();

    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

    final container = ProviderContainer();

    final globalDao = container.read(globalDietFoodsDaoProvider);
    final consumedDao = container.read(consumedDietFoodsDaoProvider);
    final statsDao = container.read(dailyFoodStatsDaoProvider);

    GlobalDietFoodRepository.instance.attachDao(globalDao);
    ConsumedDietFoodRepository.instance.attachDao(consumedDao);
    FoodStatsHistoryRepository.instance.attachDao(statsDao);

    FoodManager.instance.clearCache();
    FoodManager.instance.onDataChanged = () {
      container.read(syncOrchestratorProvider).triggerSync();
    };

    container.read(syncOrchestratorProvider);

    AppLogger.i("AppBootstrapper: Core services, repositories, and DAOs initialized successfully.");

    return UncontrolledProviderScope(
      container: container,
      child: const _AppRoot(),
    );
  }
}

class _AppRoot extends StatelessWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
