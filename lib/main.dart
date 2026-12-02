import 'package:calio/pages/calorie_counter/view_page.dart';
import 'package:calio/pages/user_history/view_model.dart';
import 'package:calio/theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;
import 'firebase_options.dart';

// Build a release version
// flutter build apk --release

// Install a Release version
// adb install build/app/outputs/flutter-apk/app-release.apk

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    const ProviderScope(
      child: _AppWithProviders(),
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
      home: CalorieCounterPage(pageDateTime: DateTime.now()),
    );
  }
}
