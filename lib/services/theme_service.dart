
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService extends ChangeNotifier {
  ThemeService._();

  static final ThemeService instance = ThemeService._();

  static const String _themeKey = 'worktime_theme_mode';

  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_themeKey);

    switch (savedTheme) {
      case 'light':
        _themeMode = ThemeMode.light;
        break;
      case 'dark':
        _themeMode = ThemeMode.dark;
        break;
      default:
        _themeMode = ThemeMode.system;
    }

    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    _themeMode = mode;

    final prefs = await SharedPreferences.getInstance();

    String value;

    switch (mode) {
      case ThemeMode.light:
        value = 'light';
        break;
      case ThemeMode.dark:
        value = 'dark';
        break;
      case ThemeMode.system:
        value = 'system';
        break;
    }

    await prefs.setString(_themeKey, value);

    notifyListeners();
  }

  static ThemeData lightTheme(Color seedColor) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E9B70),
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme.copyWith(
        onSurface: const Color(0xFF26332D),
        onSurfaceVariant: const Color(0xFF58665F),
      ),
      scaffoldBackgroundColor: const Color(0xFFF5F8F5),
      cardColor: Colors.white,
    );
  }

  static ThemeData darkTheme(Color seedColor) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E9B70),
      brightness: Brightness.dark,
      surface: const Color(0xFF1B2933),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme.copyWith(
        primary: const Color(0xFF65C99A),
        onPrimary: const Color(0xFF10251B),
        surface: const Color(0xFF1B2933),
        onSurface: Colors.white,
        onSurfaceVariant: const Color(0xFFD1DCE5),
        outlineVariant: const Color(0xFF53616B),
      ),
      scaffoldBackgroundColor: const Color(0xFF101820),
      cardColor: const Color(0xFF1B2933),
    );
  }
}
