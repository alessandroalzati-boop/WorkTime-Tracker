
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Rappresenta una festività.
class AppHoliday {
  final DateTime date;
  final String name;
  final bool isCustom;

  const AppHoliday({
    required this.date,
    required this.name,
    this.isCustom = false,
  });
}

/// Gestisce le festività nazionali, locali e personalizzate.
class HolidayService {
  static const String _storageKey = 'custom_holidays';

  /// Festività nazionali italiane con data fissa.
  static List<AppHoliday> _getFixedHolidays(int year) {
    return [
      AppHoliday(
        date: DateTime(year, 1, 1),
        name: 'Capodanno',
      ),
      AppHoliday(
        date: DateTime(year, 1, 6),
        name: 'Epifania',
      ),
      AppHoliday(
        date: DateTime(year, 4, 25),
        name: 'Festa della Liberazione',
      ),
      AppHoliday(
        date: DateTime(year, 5, 1),
        name: 'Festa dei Lavoratori',
      ),
      AppHoliday(
        date: DateTime(year, 6, 2),
        name: 'Festa della Repubblica',
      ),
      AppHoliday(
        date: DateTime(year, 6, 24),
        name: 'San Giovanni - Patrono di Torino',
      ),
      AppHoliday(
        date: DateTime(year, 8, 15),
        name: 'Ferragosto',
      ),
      AppHoliday(
        date: DateTime(year, 11, 1),
        name: 'Tutti i Santi',
      ),
      AppHoliday(
        date: DateTime(year, 12, 8),
        name: 'Immacolata Concezione',
      ),
      AppHoliday(
        date: DateTime(year, 12, 25),
        name: 'Natale',
      ),
      AppHoliday(
        date: DateTime(year, 12, 26),
        name: 'Santo Stefano',
      ),
    ];
  }

  /// Calcola automaticamente la data della Pasqua.
  static DateTime calculateEaster(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;

    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;

    return DateTime(year, month, day);
  }

  /// Recupera le festività personalizzate salvate.
  static Future<List<AppHoliday>> getCustomHolidays() async {
    final prefs = await SharedPreferences.getInstance();

    final saved = prefs.getString(_storageKey);

    if (saved == null) return [];

    try {
      final List<dynamic> decoded = jsonDecode(saved);

      return decoded.map((item) {
        return AppHoliday(
          date: DateTime.parse(item['date']),
          name: item['name'],
          isCustom: true,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Restituisce tutte le festività di un determinato anno.
  static Future<List<AppHoliday>> getHolidaysForYear(int year) async {
    final easter = calculateEaster(year);

    final easterMonday = easter.add(const Duration(days: 1));

    final holidays = [
      ..._getFixedHolidays(year),
      AppHoliday(
        date: easter,
        name: 'Pasqua',
      ),
      AppHoliday(
        date: easterMonday,
        name: 'Pasquetta',
      ),
    ];

    final customHolidays = await getCustomHolidays();

    holidays.addAll(
      customHolidays.where((holiday) => holiday.date.year == year),
    );

    holidays.sort((a, b) => a.date.compareTo(b.date));

    return holidays;
  }

  /// Cerca una festività in una determinata data.
  static Future<AppHoliday?> getHolidayForDate(DateTime date) async {
    final holidays = await getHolidaysForYear(date.year);

    for (final holiday in holidays) {
      if (holiday.date.year == date.year &&
          holiday.date.month == date.month &&
          holiday.date.day == date.day) {
        return holiday;
      }
    }

    return null;
  }

  /// Aggiunge una festività personalizzata.
  static Future<void> addCustomHoliday(
    DateTime date,
    String name,
  ) async {
    final cleanedName = name.trim();

    if (cleanedName.isEmpty) {
      throw ArgumentError('Il nome della festività non può essere vuoto.');
    }

    final holidays = await getCustomHolidays();

    // Evita duplicati nella stessa data.
    holidays.removeWhere(
      (holiday) =>
          holiday.date.year == date.year &&
          holiday.date.month == date.month &&
          holiday.date.day == date.day,
    );

    holidays.add(
      AppHoliday(
        date: DateTime(date.year, date.month, date.day),
        name: cleanedName,
        isCustom: true,
      ),
    );

    await _saveCustomHolidays(holidays);
  }

  /// Elimina una festività personalizzata.
  static Future<void> removeCustomHoliday(
    DateTime date,
  ) async {
    final holidays = await getCustomHolidays();

    holidays.removeWhere(
      (holiday) =>
          holiday.date.year == date.year &&
          holiday.date.month == date.month &&
          holiday.date.day == date.day,
    );

    await _saveCustomHolidays(holidays);
  }

  /// Salva le festività personalizzate.
  static Future<void> _saveCustomHolidays(
    List<AppHoliday> holidays,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      holidays.map((holiday) {
        return {
          'date': holiday.date.toIso8601String(),
          'name': holiday.name,
        };
      }).toList(),
    );

    await prefs.setString(_storageKey, encoded);
  }
}
