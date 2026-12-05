import 'package:shared_preferences/shared_preferences.dart';

class SortPreferences {
  static const String _keyActiveSortOption = 'active_sort_option';
  static const String _keySortDirName = 'sort_dir_name';
  static const String _keySortDirCalories = 'sort_dir_calories';
  static const String _keySortDirConsumed = 'sort_dir_consumed';
  static const String _keySortDirCalDensity = 'sort_dir_cal_density';

  final SharedPreferences _prefs;

  SortPreferences(this._prefs);

  String? get activeSortOptionName => _prefs.getString(_keyActiveSortOption);

  Future<bool> setActiveSortOptionName(String name) async {
    return await _prefs.setString(_keyActiveSortOption, name);
  }

  bool? getFieldDirection(String fieldName) {
    switch (fieldName) {
      case 'name':
        return _prefs.getBool(_keySortDirName);
      case 'calories':
        return _prefs.getBool(_keySortDirCalories);
      case 'consumed':
        return _prefs.getBool(_keySortDirConsumed);
      case 'calDensity':
        return _prefs.getBool(_keySortDirCalDensity);
      default:
        return null;
    }
  }

  Future<bool> setFieldDirection(String fieldName, bool isAscending) async {
    switch (fieldName) {
      case 'name':
        return await _prefs.setBool(_keySortDirName, isAscending);
      case 'calories':
        return await _prefs.setBool(_keySortDirCalories, isAscending);
      case 'consumed':
        return await _prefs.setBool(_keySortDirConsumed, isAscending);
      case 'calDensity':
        return await _prefs.setBool(_keySortDirCalDensity, isAscending);
      default:
        return false;
    }
  }
}
