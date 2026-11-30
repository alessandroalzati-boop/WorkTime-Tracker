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
      version: 5,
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
        workedMinutes INTEGER NOT NULL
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

  // Salva una giornata completata.
  Future<int> insertWorkDay(WorkDay workDay) async {
    final db = await database;

    return db.insert('work_days', {
      'date': workDay.date.toIso8601String(),
      'startTime': workDay.startTime,
      'endTime': workDay.endTime,
      'breakMinutes': workDay.breakMinutes,
      'workedMinutes': workDay.workedMinutes,
    });
  }

  // Registra il turno appena iniziato.
  Future<void> saveActiveShift({
    required DateTime startTime,
    required int breakMinutes,
  }) async {
    final db = await database;

    await db.insert(
      'active_shift',
      {
        'id': 1,
        'startDateTime': startTime.toIso8601String(),
        'breakMinutes': breakMinutes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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
  Future<void> completeActiveShift(WorkDay workDay) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.insert('work_days', {
        'date': workDay.date.toIso8601String(),
        'startTime': workDay.startTime,
        'endTime': workDay.endTime,
        'breakMinutes': workDay.breakMinutes,
        'workedMinutes': workDay.workedMinutes,
      });

      await txn.delete(
        'active_shift',
        where: 'id = ?',
        whereArgs: [1],
      );
    });
  }

  // Converte un orario HH:mm in minuti.
  int _toMinutes(String time) {
    final parts = time.split(':');

    return int.parse(parts[0]) * 60 +
        int.parse(parts[1]);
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

    // Gestisce i turni che terminano dopo mezzanotte.
    if (ordinaryMinutes < 0) {
      ordinaryMinutes += 24 * 60;
    }

    ordinaryMinutes -= breakMinutes;

    return ordinaryMinutes > 0 ? ordinaryMinutes : 0;
  }

  // Recupera le giornate completate e il turno in corso.
  Future<List<WorkDay>> getAllWorkDays() async {
    final db = await database;

    // Recupera la durata lavorativa ordinaria dalle Impostazioni.
    final ordinaryMinutes = await _getOrdinaryWorkMinutes();

    // Recupera le giornate completate.
    final result = await db.query(
      'work_days',
      orderBy: 'date DESC',
    );

    final days = result.map((row) {
      return WorkDay(
        id: row['id'] as int,
        date: DateTime.parse(row['date'] as String),
        startTime: row['startTime'] as String,
        endTime: row['endTime'] as String,
        breakMinutes: row['breakMinutes'] as int,
        workedMinutes: row['workedMinutes'] as int,
        ordinaryWorkMinutes: ordinaryMinutes,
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

  // Aggiorna entrata e uscita di una giornata completata,
  // ricalcola le ore lavorate e le restituisce.
  Future<int> updateWorkDayTimes({
    required int id,
    required String startTime,
    required String endTime,
  }) async {
    final db = await database;

    // Recupera la pausa già salvata per questa giornata.
    final rows = await db.query(
      'work_days',
      columns: ['breakMinutes'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (rows.isEmpty) {
      throw StateError('Giornata non trovata');
    }

    final breakMinutes = rows.first['breakMinutes'] as int;

    final rawMinutes = _toMinutes(endTime) - _toMinutes(startTime);

    // L'uscita deve essere dopo l'entrata.
    if (rawMinutes <= 0) {
      throw ArgumentError("L'uscita deve essere dopo l'entrata");
    }

    // Stessa logica della Home: sottrae la pausa solo se serve.
    final workedMinutes =
        rawMinutes <= breakMinutes ? rawMinutes : rawMinutes - breakMinutes;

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

  // Chiude la connessione al database.
  Future<void> close() async {
    if (_database == null) return;

    await _database!.close();
    _database = null;
  }
}