import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;

import 'app_bootstrapper.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/nav_observer.dart';
import 'features/home/view/home_page.dart';
import 'features/user_history/viewmodel/user_history_view_model.dart';

// Firebase:
//   firebase deploy --only firestore:rules --project calio-counter
//   firebase deploy --only firestore:rules,firestore:indexes --project calio-counter
//
// Local database (Windows):
//   %APPDATA%\com.ashwani.yadav.dev\calio
//
// Android release:
//   flutter build appbundle --release --dart-define-from-file=secrets.android.json
//   flutter build apk --release --dart-define-from-file=secrets.android.json
//   flutter run --release --dart-define-from-file=secrets.android.json
//
// Windows release:
//   flutter build windows --release --dart-define-from-file=secrets.windows.json
//   flutter run -d windows --release --dart-define-from-file=secrets.windows.json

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
      // navigatorObservers: [AppNavigatorObserver.instance],
      home: HomePanel(pageDateTime: DateTime.now()),
    );
  }
}
