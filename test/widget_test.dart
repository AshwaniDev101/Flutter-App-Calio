import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;
import 'package:flutter_test/flutter_test.dart';

import 'package:calio/main.dart';
import 'package:calio/features/user_history/viewmodel/user_history_view_model.dart';

void main() {
  testWidgets('App renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: provider.MultiProvider(
          providers: [
            provider.ChangeNotifierProvider(
              create: (_) => CalorieHistoryViewModel(pageDateTime: DateTime.now()),
            ),
          ],
          child: const MyApp(),
        ),
      ),
    );
    expect(find.byType(MyApp), findsOneWidget);
  });
}
