import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;

import 'app_bootstrapper.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/nav_observer.dart';
import 'features/home/view/home_page.dart';
import 'features/user_history/viewmodel/user_history_view_model.dart';

// Deploy firebase rules 'firebase deploy --only firestore:rules --project calio-counter '
// 'firebase deploy --only firestore:rules,firestore:indexes --project calio-counter'
// Database location 'C:\Users\Ashwin\AppData\Roaming\com.ashwani.yadav.dev\calio'

// flutter run --release
void main() async {
  final appRoot = await AppBootstrapper.initApp();
  runApp(
    UncontrolledProviderScope(
      container: appRoot.container,
      child: const _AppWithProviders(),
    ),
  );
}

class _AppWithProviders extends StatelessWidget {
  const _AppWithProviders();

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
      navigatorObservers: [AppNavigatorObserver.instance],
      home: HomePanel(pageDateTime: DateTime.now()),
    );
  }
}
