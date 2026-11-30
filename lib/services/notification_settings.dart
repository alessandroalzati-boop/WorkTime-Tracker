import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettings {
  static const String _keyHours = 'notification_hours';
  static const int _defaultHours = 9;

  static const String _keyDailyHours = 'daily_work_hours';
  static const int _defaultDailyHours = 8;

  // --- Notifiche ---
  static Future<int> getHours() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHours) ?? _defaultHours;
  }

  static Future<void> setHours(int hours) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHours, hours);
  }

  // --- Ore giornaliere standard (per straordinari) ---
  static Future<int> getDailyHours() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyHours) ?? _defaultDailyHours;
  }

  static Future<void> setDailyHours(int hours) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDailyHours, hours);
  }
}