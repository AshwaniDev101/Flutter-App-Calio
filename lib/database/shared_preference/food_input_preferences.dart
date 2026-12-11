import 'package:shared_preferences/shared_preferences.dart';

class CurrencyOption {
  final String symbol;
  final String code;
  final String name;

  const CurrencyOption({
    required this.symbol,
    required this.code,
    required this.name,
  });
}

class FoodInputPreferences {
  static const String _keyDefaultCurrencySymbol = 'default_currency_symbol';
  static const String defaultCurrencySymbol = '₹';
  static const String defaultMeasurementUnit = 'g';

  /// Top 10 world currencies including Indian Rupee.
  static const List<CurrencyOption> topCurrencies = [
    CurrencyOption(symbol: '₹', code: 'INR', name: 'Indian Rupee'),
    CurrencyOption(symbol: '\$', code: 'USD', name: 'US Dollar'),
    CurrencyOption(symbol: '€', code: 'EUR', name: 'Euro'),
    CurrencyOption(symbol: '£', code: 'GBP', name: 'British Pound'),
    CurrencyOption(symbol: '¥', code: 'JPY', name: 'Japanese Yen'),
    CurrencyOption(symbol: 'CN¥', code: 'CNY', name: 'Chinese Yuan'),
    CurrencyOption(symbol: 'A\$', code: 'AUD', name: 'Australian Dollar'),
    CurrencyOption(symbol: 'C\$', code: 'CAD', name: 'Canadian Dollar'),
    CurrencyOption(symbol: 'CHF', code: 'CHF', name: 'Swiss Franc'),
    CurrencyOption(symbol: 'S\$', code: 'SGD', name: 'Singapore Dollar'),
  ];

  static const List<String> measurementUnits = [
    'g',
    'kg',
    'mg',
    'ml',
    'L',
    'oz',
    'lb',
    'pcs',
    'serving',
    'cup',
    'tbsp',
    'tsp',
  ];

  final SharedPreferences _prefs;

  FoodInputPreferences(this._prefs);

  String get currencySymbol {
    final stored = _prefs.getString(_keyDefaultCurrencySymbol)?.trim();
    if (stored == null || stored.isEmpty) {
      return defaultCurrencySymbol;
    }
    return stored;
  }

  Future<bool> setCurrencySymbol(String symbol) async {
    final trimmed = symbol.trim();
    if (trimmed.isEmpty) return false;
    return await _prefs.setString(_keyDefaultCurrencySymbol, trimmed);
  }

  static String formatMeasurement(String formattedValue, String unit) {
    final cleanUnit = unit.trim().isEmpty ? defaultMeasurementUnit : unit.trim();
    const compactUnits = {'g', 'kg', 'mg', 'ml', 'L', 'oz', 'lb'};
    if (compactUnits.contains(cleanUnit)) {
      return '$formattedValue$cleanUnit';
    }
    return '$formattedValue $cleanUnit';
  }

  /// Normalizes weight/volume units to base grams/milliliters for calorie density sorting.
  static double normalizedQuantityForDensity(double value, String unit) {
    if (value <= 0) return 0.0;
    switch (unit) {
      case 'kg':
      case 'L':
        return value * 1000.0;
      case 'mg':
        return value / 1000.0;
      case 'oz':
        return value * 28.3495;
      case 'lb':
        return value * 453.592;
      default:
        return value;
    }
  }
}
