import 'dart:math' as math;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'core/config/calorie_config.dart';
import 'core/helpers/desktop_window_handler.dart';
import 'core/helpers/platform_helper.dart';
import 'core/sync/sync_orchestrator.dart';
import 'core/utils/logger.dart';
import 'database/drift/calorie_goal_history/calorie_goal_history_dao.dart';
import 'database/drift/consumed_food_history/consumed_food_history_dao.dart';
import 'database/drift/depository_foods/depository_foods_dao.dart';
import 'database/repository/consumed_food_history_repository.dart';
import 'database/repository/depository_food_repository.dart';
import 'database/repository/food_stats_history_repository.dart';
import 'database/repository/user_settings_repository.dart';
import 'database/shared_preference/layout_preferences.dart';
import 'features/home/viewmodel/food_manager.dart';
import 'firebase_options.dart';

class AppBootstrapper {
  static Future<UncontrolledProviderScope> initApp() async {
    WidgetsFlutterBinding.ensureInitialized();

    final prefs = await SharedPreferences.getInstance();

    if (PlatformHelper.isNativeDesktop) {
      await _initDesktopWindow(prefs);
    }

    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

    final userSettingsRepo = await UserSettingsRepository.init(
      prefs: prefs,
      maxActivityIndex: calorieLifestyleLabels.length - 1,
    );

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        userSettingsRepositoryProvider.overrideWithValue(userSettingsRepo),
      ],
    );

    final depositoryDao = container.read(depositoryFoodsDaoProvider);
    final consumedDao = container.read(consumedFoodHistoryDaoProvider);
    final goalRules = await container.read(calorieGoalHistoryDaoProvider).getAllRules();
    container.read(calorieGoalTimelineProvider.notifier).hydrateFromEntries(goalRules);

    DepositoryFoodRepository.instance.attachDao(depositoryDao);
    ConsumedFoodHistoryRepository.instance.attachDao(consumedDao);
    FoodStatsHistoryRepository.instance.attachDao(consumedDao);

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

  static Future<void> _initDesktopWindow(SharedPreferences prefs) async {
    await DesktopWindowHandler.instance.init(prefs);

    await windowManager.ensureInitialized();

    const minWindowSize = Size(400, 600);
    final layoutPrefs = LayoutPreferences(prefs);

    final savedWidth = math.max(layoutPrefs.windowWidth, minWindowSize.width);
    final savedHeight = math.max(layoutPrefs.windowHeight, minWindowSize.height);
    final isMaximized = layoutPrefs.isWindowMaximized;

    final windowOptions = WindowOptions(
      size: Size(savedWidth, savedHeight),
      minimumSize: minWindowSize,
      center: true,
    );

    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setSize(Size(savedWidth, savedHeight));
      await windowManager.show();
      await windowManager.focus();
      if (isMaximized) {
        await windowManager.maximize();
      }
    });
  }
}

class _AppRoot extends StatelessWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
