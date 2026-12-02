import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_logger.dart';

/// Manages theme state (Light, Dark, System) and persists user's selection.
class ThemeManager extends ChangeNotifier {
  static final ThemeManager instance = ThemeManager._();
  ThemeManager._();

  ThemeMode _themeMode = ThemeMode.dark; // Default to dark as per original project style
  ThemeMode get themeMode => _themeMode;

  /// Loads the saved theme mode from SharedPreferences.
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeStr = prefs.getString('theme_mode') ?? 'dark';
      _themeMode = _parseThemeMode(modeStr);
      notifyListeners();
    } catch (e) {
      AppLogger.warn('ThemeManager', 'Tema tercihi okunamadı, karanlık tema kullanılıyor', e);
      // Fallback to default dark mode if storage fails
      _themeMode = ThemeMode.dark;
    }
  }

  /// Updates the theme mode and persists it to SharedPreferences.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('theme_mode', mode.name);
    } catch (e) {
      AppLogger.warn('ThemeManager', 'Tema tercihi kaydedilemedi', e);
    }
  }

  /// Helper to convert a string name to [ThemeMode].
  ThemeMode _parseThemeMode(String name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  /// Helper checks if current mode acts as Dark Mode.
  bool isDarkMode(BuildContext context) {
    if (_themeMode == ThemeMode.system) {
      return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }
}
