import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  static const String _themeKey = 'theme_mode';
  static const String _autoThemeKey = 'auto_theme';

  bool _isDarkMode = false;
  bool _useSystemTheme = true;

  bool get isDarkMode => _isDarkMode;
  bool get useSystemTheme => _useSystemTheme;

  ThemeMode get themeMode {
    if (_useSystemTheme) return ThemeMode.system;
    return _isDarkMode ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(_themeKey) ?? false;
    _useSystemTheme = prefs.getBool(_autoThemeKey) ?? true;
    notifyListeners();
  }

  Future<void> setDarkMode(bool isDark) async {
    _isDarkMode = isDark;
    _useSystemTheme = false;
    await _saveTheme();
    notifyListeners();
  }

  Future<void> setLightMode() async {
    _isDarkMode = false;
    _useSystemTheme = false;
    await _saveTheme();
    notifyListeners();
  }

  Future<void> setSystemTheme() async {
    _useSystemTheme = true;
    await _saveTheme();
    notifyListeners();
  }

  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, _isDarkMode);
    await prefs.setBool(_autoThemeKey, _useSystemTheme);
  }
}
