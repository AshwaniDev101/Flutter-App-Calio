import 'package:calio/database/shared_preference/food_input_preferences.dart';
import 'package:calio/features/home/view/add_edit_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('FoodInputPreferences', () {
    test('defaults to Rupee and persists custom currency symbols', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final foodPrefs = FoodInputPreferences(prefs);

      expect(foodPrefs.currencySymbol, '₹');
      expect(FoodInputPreferences.topCurrencies, hasLength(10));
      expect(
        FoodInputPreferences.topCurrencies.any((c) => c.symbol == '₹'),
        isTrue,
      );

      await foodPrefs.setCurrencySymbol('€');
      expect(foodPrefs.currencySymbol, '€');

      await foodPrefs.setCurrencySymbol('AED');
      expect(foodPrefs.currencySymbol, 'AED');
    });

    test('formats measurements and normalizes density quantities', () {
      expect(FoodInputPreferences.formatMeasurement('250', 'ml'), '250ml');
      expect(FoodInputPreferences.formatMeasurement('2', 'pcs'), '2 pcs');
      expect(
        FoodInputPreferences.normalizedQuantityForDensity(1.5, 'kg'),
        1500.0,
      );
      expect(
        FoodInputPreferences.normalizedQuantityForDensity(2.0, 'L'),
        2000.0,
      );
    });
  });

  group('DietFoodDialog', () {
    testWidgets('adds food with selected unit, currency dropdown, and saves default currency', (tester) async {
      SharedPreferences.setMockInitialValues({});
      String? savedName;
      String? savedDescription;
      double? savedCalories;
      double? savedMeasure;
      String? savedUnit;
      double? savedPrice;
      String? savedCurrency;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  DietFoodDialog.add(
                    context,
                    (id, name, cal, measurementValue, measurementType, price, currency, description) {
                      savedName = name;
                      savedDescription = description;
                      savedCalories = cal;
                      savedMeasure = measurementValue;
                      savedUnit = measurementType;
                      savedPrice = price;
                      savedCurrency = currency;
                    },
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Enter food name, description, weight/measure, price, calories
      await tester.enterText(find.widgetWithText(TextFormField, 'Food Name *'), 'Milk');
      await tester.enterText(find.widgetWithText(TextFormField, 'Description (Optional)'), 'Fresh whole milk');
      await tester.enterText(find.widgetWithText(TextFormField, 'Weight / Measure (Optional)'), '500');
      await tester.enterText(find.widgetWithText(TextFormField, 'Price (Optional)'), '35');
      await tester.enterText(find.widgetWithText(TextFormField, 'Calories *'), '300');

      // Select 'ml' unit from dropdown
      await tester.tap(find.byTooltip('Select unit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ml').last);
      await tester.pumpAndSettle();

      // Select '$' from currency dropdown
      await tester.tap(find.byTooltip('Select currency'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('USD').last);
      await tester.pumpAndSettle();

      // Submit
      await tester.tap(find.widgetWithText(FilledButton, 'Add Food'));
      await tester.pumpAndSettle();

      expect(savedName, 'Milk');
      expect(savedDescription, 'Fresh whole milk');
      expect(savedMeasure, 500.0);
      expect(savedUnit, 'ml');
      expect(savedPrice, 35.0);
      expect(savedCurrency, '\$');
      expect(savedCalories, 300.0);

      final prefs = await SharedPreferences.getInstance();
      expect(FoodInputPreferences(prefs).currencySymbol, '\$');
    });

    testWidgets('accepts custom currency symbol in text field and persists it as default', (tester) async {
      SharedPreferences.setMockInitialValues({'default_currency_symbol': '€'});
      String? savedCurrency;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  DietFoodDialog.add(
                    context,
                    (id, name, cal, measurementValue, measurementType, price, currency, description) {
                      savedCurrency = currency;
                    },
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Loaded default from SharedPreferences
      expect(find.widgetWithText(TextFormField, '€'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Food Name *'), 'Coffee');
      await tester.enterText(find.widgetWithText(TextFormField, 'Price (Optional)'), '12');
      await tester.enterText(find.widgetWithText(TextFormField, 'Sym'), '฿');
      await tester.enterText(find.widgetWithText(TextFormField, 'Calories *'), '5');

      await tester.tap(find.widgetWithText(FilledButton, 'Add Food'));
      await tester.pumpAndSettle();

      expect(savedCurrency, '฿');
      final prefs = await SharedPreferences.getInstance();
      expect(FoodInputPreferences(prefs).currencySymbol, '฿');
    });

    testWidgets('edit dialog pre-populates description, unit, price, and currency', (tester) async {
      SharedPreferences.setMockInitialValues({});
      String? editedDescription;
      String? editedUnit;
      double? editedPrice;
      String? editedCurrency;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  DietFoodDialog.edit(
                    context,
                    'id-1',
                    'Rice',
                    350,
                    1.5,
                    'kg',
                    120,
                    '₹',
                    (id, name, cal, measurementValue, measurementType, price, currency, description) {
                      editedUnit = measurementType;
                      editedPrice = price;
                      editedCurrency = currency;
                      editedDescription = description;
                    },
                    initialDescription: 'Steamed basmati',
                  );
                },
                child: const Text('Edit'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Rice'), findsOneWidget);
      expect(find.text('Steamed basmati'), findsOneWidget);
      expect(find.text('1.5'), findsOneWidget);
      expect(find.text('kg'), findsOneWidget);
      expect(find.text('120'), findsOneWidget);
      final symField = tester.widget<TextFormField>(
        find.ancestor(
          of: find.text('Sym'),
          matching: find.byType(TextFormField),
        ),
      );
      expect(symField.controller?.text, '₹');

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(editedDescription, 'Steamed basmati');
      expect(editedUnit, 'kg');
      expect(editedPrice, 120.0);
      expect(editedCurrency, '₹');
    });

    testWidgets('ignores duplicate rapid taps on Add Food while submitting', (tester) async {
      SharedPreferences.setMockInitialValues({});
      int saveCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  DietFoodDialog.add(
                    context,
                    (id, name, cal, measurementValue, measurementType, price, currency, description) {
                      saveCount++;
                    },
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextFormField, 'Food Name *'), 'Eggs');
      await tester.enterText(find.widgetWithText(TextFormField, 'Calories *'), '140');

      final addBtn = find.widgetWithText(FilledButton, 'Add Food');
      await tester.tap(addBtn);
      await tester.tap(addBtn, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(saveCount, 1);
      expect(find.text('Open'), findsOneWidget);
    });
  });
}
