import 'package:shared_preferences/shared_preferences.dart';

class LayoutPreferences {
  static const String _keyWindowWidth = 'window_width';
  static const String _keyWindowHeight = 'window_height';
  static const String _keyIsWindowMaximized = 'is_window_maximized';

  static const double defaultWindowWidth = 1280.0;
  static const double defaultWindowHeight = 800.0;

  final SharedPreferences _prefs;

  LayoutPreferences(this._prefs);

  double get windowWidth => _prefs.getDouble(_keyWindowWidth) ?? defaultWindowWidth;
  double get windowHeight => _prefs.getDouble(_keyWindowHeight) ?? defaultWindowHeight;
  bool get isWindowMaximized => _prefs.getBool(_keyIsWindowMaximized) ?? false;

  Future<bool> setWindowSize(double width, double height) async {
    final wResult = await _prefs.setDouble(_keyWindowWidth, width);
    final hResult = await _prefs.setDouble(_keyWindowHeight, height);
    return wResult && hResult;
  }

  Future<bool> setWindowMaximized(bool value) async {
    return await _prefs.setBool(_keyIsWindowMaximized, value);
  }
}
