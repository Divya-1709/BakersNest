import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _key = 'bakers_nest_theme';

  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  ThemeProvider() {
    _init();
  }

  // Initialize theme from storage
  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);

    if (saved == 'dark') {
      _mode = ThemeMode.dark;
    } else {
      _mode = ThemeMode.light;
    }

    notifyListeners();
  }

  // Toggle theme
  Future<void> toggleTheme() async {
    final newMode =
    _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;

    _mode = newMode;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      newMode == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  // Set dark theme
  Future<void> setDark() async {
    _mode = ThemeMode.dark;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, 'dark');
  }

  // Set light theme
  Future<void> setLight() async {
    _mode = ThemeMode.light;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, 'light');
  }
}