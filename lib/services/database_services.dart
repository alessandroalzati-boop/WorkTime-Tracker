
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/work_day.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();

  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('worktime.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return openDatabase(
      path,
      version: 6,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  // Crea le tabelle del database.
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE work_days (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        startTime TEXT NOT NULL,
        endTime TEXT NOT NULL,
        breakMinutes INTEGER NOT NULL,
        workedMinutes INTEGER NOT NULL,
        dayType TEXT NOT NULL DEFAULT 'work'
      )
    ''');

    await _createSettingsTable(db);
    await _createActiveShiftTable(db);
    await _createPreferencesTable(db);
  }

  // Aggiorna il database quando cambia versione.
  Future<void> _upgradeDB(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createSettingsTable(db);
    }

    if (oldVersion < 3) {
      await _createActiveShiftTable(db);
    }

    if (oldVersion < 4) {
      await _createPreferencesTable(
        db,
        includeProfileImage: false,
      );
    }

    if (oldVersion < 5) {
      await db.execute('''
        ALTER TABLE app_preferences
        ADD COLUMN profileImage BLOB
      ''');
    }

    if (oldVersion < 6) {
      await db.execute('''
        ALTER TABLE work_days
        ADD COLUMN dayType TEXT NOT NULL DEFAULT 'work'
      ''');
    }
  }

  // Crea la tabella delle impostazioni lavorative.
  Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE work_settings (
        id INTEGER PRIMARY KEY,
        entryTime TEXT NOT NULL,
        exitTime TEXT NOT NULL,
        breakMinutes INTEGER NOT NULL
      )
    ''');

    await db.insert('work_settings', {
      'id': 1,
      'entryTime': '09:00',
      'exitTime': '17:00',
      'breakMinutes': 60,
    });
  }

  // Crea la tabella del turno attivo.
  Future<void> _createActiveShiftTable(Database db) async {
    await db.execute('''
      CREATE TABLE active_shift (
        id INTEGER PRIMARY KEY,
        startDateTime TEXT NOT NULL,
        breakMinutes INTEGER NOT NULL
      )
    ''');
  }

  // Crea la tabella delle preferenze grafiche.
  Future<void> _createPreferencesTable(
    Database db, {
    bool includeProfileImage = true,
  }) async {
    await db.execute('''
      CREATE TABLE app_preferences (
        id INTEGER PRIMARY KEY,
        backgroundImage BLOB
        ${includeProfileImage ? ', profileImage BLOB' : ''}
      )
    ''');
  }

  // Recupera le impostazioni lavorative.
  Future<Map<String, dynamic>> getWorkSettings() async {
    final db = await database;

    final result = await db.query(
      'work_settings',
      where: 'id = ?',
      whereArgs: [1],
    );

    if (result.isEmpty) {
      return {
        'entryTime': '09:00',
        'exitTime': '17:00',
        'breakMinutes': 60,
      };
    }

    return result.first;
  }

  // Salva le impostazioni lavorative.
  Future<void> saveWorkSettings({
    required String entryTime,
    required String exitTime,
    required int breakMinutes,
  }) async {
    final db = await database;

    if (breakMinutes < 0) {
      throw ArgumentError('La pausa non può essere negativa.');
    }

    await db.insert(
      'work_settings',
      {
        'id': 1,
        'entryTime': entryTime,
        'exitTime': exitTime,
        'breakMinutes': breakMinutes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Converte una data in formato adatto al database.
  String _dateToDatabase(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.toIso8601String();
  }

  // Controlla se esiste già una registrazione per una data.
  Future<bool> _dateAlreadyExists(
    DatabaseExecutor db,
    DateTime date, {
    int? excludedId,
  }) async {
    final formattedDate = _dateToDatabase(date);

    final result = await db.query(
      'work_days',
      where: excludedId == null
          ? 'date = ?'
          : 'date = ? AND id != ?',
      whereArgs: excludedId == null
          ? [formattedDate]
          : [formattedDate, excludedId],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  // Controlla se esiste già una registrazione per il giorno indicato.
  Future<bool> hasWorkDayForDate(DateTime date) async {
    final db = await database;
    return _dateAlreadyExists(db, date);
  }

  // Converte un orario HH:mm in minuti.
  int _toMinutes(String time) {
    final parts = time.split(':');

    if (parts.length != 2) {
      throw ArgumentError('Formato orario non valido.');
    }

    final hours = int.tryParse(parts[0]);
    final minutes = int.tryParse(parts[1]);

    if (hours == null ||
        minutes == null ||
        hours < 0 ||
        hours > 23 ||
        minutes < 0 ||
        minutes > 59) {
      throw ArgumentError('Orario non valido.');
    }

    return hours * 60 + minutes;
  }

  // Calcola le ore lavorate sottraendo la pausa.
  int _calculateWorkedMinutes({
    required String startTime,
    required String endTime,
    required int breakMinutes,
  }) {
    if (breakMinutes < 0) {
      throw ArgumentError('La pausa non può essere negativa.');
    }

    final rawMinutes =
        _toMinutes(endTime) - _toMinutes(startTime);

    if (rawMinutes <= 0) {
      throw ArgumentError(
        "L'uscita deve essere dopo l'entrata.",
      );
    }

    return rawMinutes <= breakMinutes
        ? rawMinutes
        : rawMinutes - breakMinutes;
  }

  // Salva una giornata lavorativa evitando duplicati.
  Future<int> insertWorkDay(WorkDay workDay) async {
    if (workDay.isHoliday) {
      throw ArgumentError(
        'Usa insertHolidayDay per registrare una giornata di ferie.',
      );
    }

    final workedMinutes = _calculateWorkedMinutes(
      startTime: workDay.startTime,
      endTime: workDay.endTime,
      breakMinutes: workDay.breakMinutes,
    );

    final db = await database;

    return db.transaction((txn) async {
      final exists = await _dateAlreadyExists(
        txn,
        workDay.date,
      );

      if (exists) {
        throw StateError(
          'Esiste già una registrazione per questa data.',
        );
      }

      return txn.insert('work_days', {
        'date': _dateToDatabase(workDay.date),
        'startTime': workDay.startTime,
        'endTime': workDay.endTime,
        'breakMinutes': workDay.breakMinutes,
        'workedMinutes': workedMinutes,
        'dayType': 'work',
      });
    });
  }

  // Inserisce una singola giornata di ferie.
  Future<int> insertHolidayDay(DateTime date) async {
    final db = await database;

    return db.transaction((txn) async {
      final exists = await _dateAlreadyExists(txn, date);

      if (exists) {
        throw StateError(
          'Esiste già una registrazione per questa data.',
        );
      }

      return txn.insert('work_days', {
        'date': _dateToDatabase(date),
        'startTime': '--:--',
        'endTime': '--:--',
        'breakMinutes': 0,
        'workedMinutes': 0,
        'dayType': 'holiday',
      });
    });
  }

  // Inserisce ferie per un intervallo di date, estremi inclusi.
  // Comprende anche sabati e domeniche.
  Future<int> insertHolidayRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final start = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    final end = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
    );

    if (end.isBefore(start)) {
      throw ArgumentError(
        'La data finale non può precedere quella iniziale.',
      );
    }

    final db = await database;

    return db.transaction((txn) async {
      int insertedDays = 0;

      for (
        DateTime date = start;
        !date.isAfter(end);
        date = date.add(const Duration(days: 1))
      ) {
        final exists = await _dateAlreadyExists(txn, date);

        if (exists) {
          throw StateError(
            'Esiste già una registrazione per il '
            '${date.day}/${date.month}/${date.year}. '
            'Nessuna nuova giornata è stata inserita.',
          );
        }

        await txn.insert('work_days', {
          'date': _dateToDatabase(date),
          'startTime': '--:--',
          'endTime': '--:--',
          'breakMinutes': 0,
          'workedMinutes': 0,
          'dayType': 'holiday',
        });

        insertedDays++;
      }

      return insertedDays;
    });
  }

  // Registra il turno appena iniziato, evitando duplicati.
  Future<void> saveActiveShift({
    required DateTime startTime,
    required int breakMinutes,
  }) async {
    if (breakMinutes < 0) {
      throw ArgumentError('La pausa non può essere negativa.');
    }

    final db = await database;

    await db.transaction((txn) async {
      // Controlla se esiste già una registrazione per questa data.
      final exists = await _dateAlreadyExists(txn, startTime);

      if (exists) {
        throw StateError(
          'Esiste già una registrazione per questa data. '
          'Non puoi avviare un nuovo turno.',
        );
      }

      // Controlla se esiste già un turno attivo.
      final activeShift = await txn.query(
        'active_shift',
        where: 'id = ?',
        whereArgs: [1],
      );

      if (activeShift.isNotEmpty) {
        throw StateError('Esiste già un turno attivo.');
      }

      // Salva il nuovo turno senza sovrascrivere quello precedente.
      await txn.insert('active_shift', {
        'id': 1,
        'startDateTime': startTime.toIso8601String(),
        'breakMinutes': breakMinutes,
      });
    });
  }

  // Recupera il turno ancora aperto.
  Future<Map<String, dynamic>?> getActiveShift() async {
    final db = await database;

    final result = await db.query(
      'active_shift',
      where: 'id = ?',
      whereArgs: [1],
    );

    if (result.isEmpty) return null;

    return result.first;
  }

  // Completa il turno e lo salva in una transazione.
  // Se esiste già una registrazione per la data,
  // non sovrascrive i dati esistenti.
  Future<void> completeActiveShift(WorkDay workDay) async {
    final db = await database;

    await db.transaction((txn) async {
      final exists = await _dateAlreadyExists(
        txn,
        workDay.date,
      );

      if (exists) {
        throw StateError(
          'Esiste già una registrazione per questa data. '
          'Il turno attivo non è stato eliminato.',
        );
      }

      await txn.insert('work_days', {
        'date': _dateToDatabase(workDay.date),
        'startTime': workDay.startTime,
        'endTime': workDay.endTime,
        'breakMinutes': workDay.breakMinutes,
        'workedMinutes': workDay.workedMinutes,
        'dayType': 'work',
      });

      await txn.delete(
        'active_shift',
        where: 'id = ?',
        whereArgs: [1],
      );
    });
  }

  // Calcola i minuti di lavoro ordinario dalle Impostazioni.
  Future<int> _getOrdinaryWorkMinutes() async {
    final settings = await getWorkSettings();

    final entryTime = settings['entryTime'] as String;
    final exitTime = settings['exitTime'] as String;
    final breakMinutes = settings['breakMinutes'] as int;

    final entryMinutes = _toMinutes(entryTime);
    final exitMinutes = _toMinutes(exitTime);

    int ordinaryMinutes = exitMinutes - entryMinutes;

    if (ordinaryMinutes < 0) {
      ordinaryMinutes += 24 * 60;
    }

    ordinaryMinutes -= breakMinutes;

    return ordinaryMinutes > 0 ? ordinaryMinutes : 0;
  }

  // Recupera le giornate completate e il turno in corso.
  Future<List<WorkDay>> getAllWorkDays() async {
    final db = await database;

    final ordinaryMinutes = await _getOrdinaryWorkMinutes();

    final result = await db.query(
      'work_days',
      orderBy: 'date DESC',
    );

    final days = result.map((row) {
      final dayType = row['dayType'] as String? ?? 'work';

      return WorkDay(
        id: row['id'] as int,
        date: DateTime.parse(row['date'] as String),
        startTime: row['startTime'] as String,
        endTime: row['endTime'] as String,
        breakMinutes: row['breakMinutes'] as int,
        workedMinutes: row['workedMinutes'] as int,
        ordinaryWorkMinutes: ordinaryMinutes,
        type: dayType == 'holiday'
            ? WorkDayType.holiday
            : WorkDayType.work,
      );
    }).toList();

    // Recupera il turno ancora in corso.
    final activeShift = await getActiveShift();

    if (activeShift != null) {
      final start = DateTime.parse(
        activeShift['startDateTime'] as String,
      );

      final activeBreakMinutes =
          activeShift['breakMinutes'] as int;

      final elapsed = DateTime.now().difference(start);

      days.add(
        WorkDay(
          date: DateTime(start.year, start.month, start.day),
          startTime: _formatTime(start),
          endTime: '--:--',
          breakMinutes: activeBreakMinutes,
          workedMinutes: elapsed.inMinutes,
          isInProgress: true,
          ordinaryWorkMinutes: ordinaryMinutes,
        ),
      );
    }

    days.sort((a, b) => b.date.compareTo(a.date));

    return days;
  }

  // Formatta un orario nel formato HH:mm.
  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  // Modifica entrata e uscita di una giornata.
  Future<int> updateWorkDayTimes({
    required int id,
    required String startTime,
    required String endTime,
  }) async {
    final db = await database;

    final rows = await db.query(
      'work_days',
      columns: ['breakMinutes', 'dayType'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (rows.isEmpty) {
      throw StateError('Giornata non trovata.');
    }

    if (rows.first['dayType'] == 'holiday') {
      throw StateError('La giornata è registrata come ferie.');
    }

    final breakMinutes = rows.first['breakMinutes'] as int;

    final workedMinutes = _calculateWorkedMinutes(
      startTime: startTime,
      endTime: endTime,
      breakMinutes: breakMinutes,
    );

    await db.update(
      'work_days',
      {
        'startTime': startTime,
        'endTime': endTime,
        'workedMinutes': workedMinutes,
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    return workedMinutes;
  }

  // Modifica data, entrata, uscita e pausa di una giornata.
  Future<int> updateWorkDay({
    required int id,
    required DateTime date,
    required String startTime,
    required String endTime,
    required int breakMinutes,
  }) async {
    final db = await database;

    final workedMinutes = _calculateWorkedMinutes(
      startTime: startTime,
      endTime: endTime,
      breakMinutes: breakMinutes,
    );

    return db.transaction((txn) async {
      final existing = await txn.query(
        'work_days',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (existing.isEmpty) {
        throw StateError('Giornata non trovata.');
      }

      final dateExists = await _dateAlreadyExists(
        txn,
        date,
        excludedId: id,
      );

      if (dateExists) {
        throw StateError(
          'Esiste già una registrazione per questa data.',
        );
      }

      await txn.update(
        'work_days',
        {
          'date': _dateToDatabase(date),
          'startTime': startTime,
          'endTime': endTime,
          'breakMinutes': breakMinutes,
          'workedMinutes': workedMinutes,
          'dayType': 'work',
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      return workedMinutes;
    });
  }

  // Trasforma una giornata lavorativa in ferie.
  Future<void> convertWorkDayToHoliday(int id) async {
    final db = await database;

    final updated = await db.update(
      'work_days',
      {
        'startTime': '--:--',
        'endTime': '--:--',
        'breakMinutes': 0,
        'workedMinutes': 0,
        'dayType': 'holiday',
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    if (updated == 0) {
      throw StateError('Giornata non trovata.');
    }
  }

  // Trasforma una giornata di ferie in giornata lavorativa.
  Future<void> convertHolidayToWorkDay({
    required int id,
    required String startTime,
    required String endTime,
    required int breakMinutes,
  }) async {
    final db = await database;

    final workedMinutes = _calculateWorkedMinutes(
      startTime: startTime,
      endTime: endTime,
      breakMinutes: breakMinutes,
    );

    final updated = await db.update(
      'work_days',
      {
        'startTime': startTime,
        'endTime': endTime,
        'breakMinutes': breakMinutes,
        'workedMinutes': workedMinutes,
        'dayType': 'work',
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    if (updated == 0) {
      throw StateError('Giornata non trovata.');
    }
  }

  // Converte i dati dell'immagine in Uint8List.
  Uint8List? _convertImage(dynamic image) {
    if (image == null) return null;

    if (image is Uint8List) return image;

    if (image is List<int>) {
      return Uint8List.fromList(image);
    }

    return null;
  }

  // Recupera l'immagine di sfondo.
  Future<Uint8List?> getBackgroundImage() async {
    final db = await database;

    final result = await db.query(
      'app_preferences',
      columns: ['backgroundImage'],
      where: 'id = ?',
      whereArgs: [1],
    );

    if (result.isEmpty) return null;

    return _convertImage(result.first['backgroundImage']);
  }

  // Salva l'immagine di sfondo.
  Future<void> saveBackgroundImage(Uint8List imageBytes) async {
    final db = await database;

    await db.insert(
      'app_preferences',
      {
        'id': 1,
        'backgroundImage': imageBytes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Elimina lo sfondo personalizzato.
  Future<void> clearBackgroundImage() async {
    final db = await database;

    await db.update(
      'app_preferences',
      {'backgroundImage': null},
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  // Recupera la foto del profilo.
  Future<Uint8List?> getProfileImage() async {
    final db = await database;

    final result = await db.query(
      'app_preferences',
      columns: ['profileImage'],
      where: 'id = ?',
      whereArgs: [1],
    );

    if (result.isEmpty) return null;

    return _convertImage(result.first['profileImage']);
  }

  // Salva la foto del profilo.
  Future<void> saveProfileImage(Uint8List imageBytes) async {
    final db = await database;

    await db.insert(
      'app_preferences',
      {
        'id': 1,
        'profileImage': imageBytes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Elimina solamente la foto del profilo.
  Future<void> clearProfileImage() async {
    final db = await database;

    await db.update(
      'app_preferences',
      {'profileImage': null},
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  // Elimina una giornata completata.
  Future<int> deleteWorkDay(int id) async {
    final db = await database;

    return db.delete(
      'work_days',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Chiude la connessione al database.
  Future<void> close() async {
    if (_database == null) return;

    await _database!.close();
    _database = null;
  }
}
