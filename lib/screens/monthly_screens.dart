
import 'dart:async';

import 'package:flutter/material.dart';

import '../models/work_day.dart';
import '../services/database_services.dart';
import '../services/comments_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/summary_card.dart';

class MonthlyScreen extends StatefulWidget {
  const MonthlyScreen({super.key});

  @override
  State<MonthlyScreen> createState() => _MonthlyScreenState();
}

class _MonthlyScreenState extends State<MonthlyScreen> {
  DateTime _selectedMonth = DateTime.now();

  List<WorkDay> _allDays = [];

  Map<String, String> _comments = {};

  Timer? _refreshTimer;

  bool _isLoading = true;
  String? _error;

  final Set<int> _expandedWeeks = {};

  final List<String> _monthNames = [
    'Gennaio',
    'Febbraio',
    'Marzo',
    'Aprile',
    'Maggio',
    'Giugno',
    'Luglio',
    'Agosto',
    'Settembre',
    'Ottobre',
    'Novembre',
    'Dicembre',
  ];

  @override
  void initState() {
    super.initState();

    _loadDays();

    _refreshTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _loadDays(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDays() async {
    try {
      final days = await DatabaseService.instance.getAllWorkDays();
      final comments = await CommentsService.instance.getAllComments();

      if (!mounted) return;

      setState(() {
        _allDays = days;
        _comments = comments;
        _error = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red : appGreen,
      ),
    );
  }

  void _changeMonth(int difference) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + difference,
      );

      _expandedWeeks.clear();
    });
  }

  List<WorkDay> get _monthDays {
    final Map<String, WorkDay> aggregated = {};

    for (final day in _allDays) {
      if (day.date.year != _selectedMonth.year ||
          day.date.month != _selectedMonth.month) {
        continue;
      }

      final key =
          '${day.date.year}-${day.date.month}-${day.date.day}';

      final existing = aggregated[key];

      if (existing == null || day.isHoliday) {
        aggregated[key] = day;
      }
    }

    return aggregated.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  int get _totalMinutes => _monthDays
      .where((day) => !day.isHoliday)
      .fold(0, (total, day) => total + day.workedMinutes);

  int get _totalOvertimeMinutes => _monthDays
      .where((day) => !day.isHoliday)
      .fold(0, (total, day) => total + day.overtimeMinutes);

  int get _totalDays =>
      _monthDays.where((day) => !day.isHoliday).length;

  int get _holidayDays =>
      _monthDays.where((day) => day.isHoliday).length;

  int get _averageMinutes {
    if (_totalDays == 0) return 0;

    return (_totalMinutes / _totalDays).round();
  }

  DateTime _mondayOfWeek(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day - (date.weekday - 1),
    );
  }

  List<DateTime> get _weekMondays {
    final firstDay = DateTime(
      _selectedMonth.year,
      _selectedMonth.month,
      1,
    );

    final lastDay = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    );

    DateTime currentMonday = _mondayOfWeek(firstDay);

    final List<DateTime> mondays = [];

    while (!currentMonday.isAfter(lastDay)) {
      mondays.add(currentMonday);

      currentMonday = currentMonday.add(
        const Duration(days: 7),
      );
    }

    return mondays;
  }

  List<_DayWithShift> _daysForWeek(DateTime monday) {
    final firstDayOfMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month,
      1,
    );

    final lastDayOfMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    );

    final List<_DayWithShift> result = [];

    for (int i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));

      if (day.isBefore(firstDayOfMonth) ||
          day.isAfter(lastDayOfMonth)) {
        continue;
      }

      final existing = _monthDays.firstWhere(
        (d) =>
            d.date.year == day.year &&
            d.date.month == day.month &&
            d.date.day == day.day,
        orElse: () => WorkDay(
          date: day,
          startTime: '--:--',
          endTime: '--:--',
          breakMinutes: 0,
          workedMinutes: 0,
        ),
      );

      result.add(
        _DayWithShift(
          date: day,
          shift: existing,
        ),
      );
    }

    return result;
  }

  String _formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    return '${hours}h '
        '${remainingMinutes.toString().padLeft(2, '0')}m';
  }

  String _formatDate(DateTime date) {
    final weekDays = [
      'Lun',
      'Mar',
      'Mer',
      'Gio',
      'Ven',
      'Sab',
      'Dom',
    ];

    return '${weekDays[date.weekday - 1]} ${date.day}';
  }

  String _dateToString(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String get _formattedMonth {
    return '${_monthNames[_selectedMonth.month - 1]} '
        '${_selectedMonth.year}';
  }

  void _toggleWeek(DateTime monday) {
    final key = monday.millisecondsSinceEpoch ~/ 1000;

    setState(() {
      if (_expandedWeeks.contains(key)) {
        _expandedWeeks.remove(key);
      } else {
        _expandedWeeks.add(key);
      }
    });
  }

  TimeOfDay _parseTime(
    String value, {
    TimeOfDay? fallback,
  }) {
    final parts = value.split(':');

    if (parts.length != 2) {
      return fallback ?? const TimeOfDay(hour: 9, minute: 0);
    }

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return fallback ?? const TimeOfDay(hour: 9, minute: 0);
    }

    return TimeOfDay(
      hour: hour,
      minute: minute,
    );
  }

  String _timeToString(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  // Aggiunge o modifica un commento.
  // Il controller viene gestito dal dialogo dedicato.
  Future<void> _editComment(WorkDay day) async {
    if (day.id == null || day.isHoliday || day.isInProgress) {
      return;
    }

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _CommentDialog(
        dateLabel: _dateToString(day.date),
        initialComment: _comments[day.id.toString()] ?? '',
      ),
    );

    if (!mounted || result == null) return;

    try {
      await CommentsService.instance.saveComment(
        day.id!,
        result,
      );

      await _loadDays();

      if (!mounted) return;

      _showMessage('Commento salvato!');
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Errore nel salvataggio del commento: $error',
        error: true,
      );
    }
  }

  // Elimina una giornata di lavoro o di ferie.
  Future<void> _deleteDay(WorkDay day) async {
    if (day.id == null || day.isInProgress) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare la giornata?'),
        content: Text(
          'Vuoi eliminare la registrazione del '
          '${_dateToString(day.date)}?\n\n'
          'La giornata non verrà più conteggiata '
          'come lavoro o ferie.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseService.instance.deleteWorkDay(day.id!);

      await CommentsService.instance.deleteComment(day.id!);

      await _loadDays();

      if (!mounted) return;

      _showMessage('Giornata eliminata.');
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Errore durante l\'eliminazione: $error',
        error: true,
      );
    }
  }

  Future<void> _manageDay(_DayWithShift item) async {
    final day = item.shift;

    if (day.isInProgress) {
      _showMessage(
        'Non puoi modificare una giornata mentre il timer è attivo.',
      );
      return;
    }

    final hasRecord = day.id != null;

    String? action;

    if (!hasRecord) {
      action = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(_dateToString(item.date)),
          content: const Text(
            'Cosa vuoi registrare per questa giornata?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annulla'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'holiday');
              },
              child: const Text('Ferie'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'work');
              },
              child: const Text('Lavoro'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'range');
              },
              child: const Text('Ferie per intervallo'),
            ),
          ],
        ),
      );
    } else if (day.isHoliday) {
      action = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(_dateToString(item.date)),
          content: const Text(
            'Questa giornata è registrata come ferie.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annulla'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'range');
              },
              child: const Text('Ferie per intervallo'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'delete');
              },
              child: const Text('Elimina giornata'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'work');
              },
              child: const Text('Converti in lavoro'),
            ),
          ],
        ),
      );
    } else {
      action = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(_dateToString(item.date)),
          content: const Text(
            'Questa giornata è registrata come lavoro.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annulla'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'holiday');
              },
              child: const Text('Converti in ferie'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'range');
              },
              child: const Text('Ferie per intervallo'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'comment');
              },
              child: const Text('Commento'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'delete');
              },
              child: const Text('Elimina giornata'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'edit');
              },
              child: const Text('Modifica lavoro'),
            ),
          ],
        ),
      );
    }

    if (!mounted || action == null) return;

    if (action == 'work' || action == 'edit') {
      await _showWorkEditor(
        initialDate: item.date,
        existing: (action == 'edit' || day.isHoliday)
            ? day
            : null,
      );
    } else if (action == 'holiday') {
      await _saveHoliday(day);
    } else if (action == 'range') {
      await _showHolidayRange();
    } else if (action == 'comment') {
      await _editComment(day);
    } else if (action == 'delete') {
      await _deleteDay(day);
    }
  }

  Future<void> _showWorkEditor({
    required DateTime initialDate,
    WorkDay? existing,
  }) async {
    final settings =
        await DatabaseService.instance.getWorkSettings();

    if (!mounted) return;

    final defaultEntry = _parseTime(
      settings['entryTime'] as String? ?? '09:00',
    );

    final defaultExit = _parseTime(
      settings['exitTime'] as String? ?? '17:00',
    );

    DateTime selectedDate = DateTime(
      existing?.date.year ?? initialDate.year,
      existing?.date.month ?? initialDate.month,
      existing?.date.day ?? initialDate.day,
    );

    TimeOfDay entryTime =
        existing == null || existing.isHoliday
            ? defaultEntry
            : _parseTime(
                existing.startTime,
                fallback: defaultEntry,
              );

    TimeOfDay exitTime =
        existing == null || existing.isHoliday
            ? defaultExit
            : _parseTime(
                existing.endTime,
                fallback: defaultExit,
              );

    int breakMinutes =
        existing == null || existing.isHoliday
            ? settings['breakMinutes'] as int? ?? 60
            : existing.breakMinutes;

    final breakController = TextEditingController(
      text: breakMinutes.toString(),
    );

    String? errorMessage;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> chooseDate() async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                helpText: 'Seleziona il giorno lavorativo',
              );

              if (picked != null) {
                setDialogState(() {
                  selectedDate = picked;
                });
              }
            }

            Future<void> chooseEntry() async {
              final picked = await showTimePicker(
                context: context,
                initialTime: entryTime,
                helpText: 'Ora di entrata',
                builder: (context, child) {
                  return MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      alwaysUse24HourFormat: true,
                    ),
                    child: child!,
                  );
                },
              );

              if (picked != null) {
                setDialogState(() {
                  entryTime = picked;
                });
              }
            }

            Future<void> chooseExit() async {
              final picked = await showTimePicker(
                context: context,
                initialTime: exitTime,
                helpText: 'Ora di uscita',
                builder: (context, child) {
                  return MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      alwaysUse24HourFormat: true,
                    ),
                    child: child!,
                  );
                },
              );

              if (picked != null) {
                setDialogState(() {
                  exitTime = picked;
                });
              }
            }

            return AlertDialog(
              title: Text(
                existing == null || existing.isHoliday
                    ? 'Nuova giornata lavorativa'
                    : 'Modifica giornata',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Data',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: chooseDate,
                      icon: const Icon(Icons.calendar_today),
                      label: Text(_dateToString(selectedDate)),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Entrata',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: chooseEntry,
                      icon: const Icon(Icons.login),
                      label: Text(_timeToString(entryTime)),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Uscita',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: chooseExit,
                      icon: const Icon(Icons.logout),
                      label: Text(_timeToString(exitTime)),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pausa in minuti',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: breakController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Es. 60',
                        border: OutlineInputBorder(),
                        suffixText: 'minuti',
                      ),
                      onChanged: (value) {
                        breakMinutes = int.tryParse(value) ?? -1;
                      },
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'La pausa iniziale viene presa dalle '
                      'Impostazioni. Puoi modificarla anche '
                      'per questa giornata.',
                      style: TextStyle(
                        fontSize: 12,
                        color: appGrey,
                      ),
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Annulla'),
                ),
                FilledButton(
                  onPressed: () async {
                    final parsedBreak =
                        int.tryParse(breakController.text.trim());

                    if (parsedBreak == null || parsedBreak < 0) {
                      setDialogState(() {
                        errorMessage = 'Inserisci una pausa valida.';
                      });
                      return;
                    }

                    final start = _timeToString(entryTime);
                    final end = _timeToString(exitTime);

                    if (exitTime.hour * 60 + exitTime.minute <=
                        entryTime.hour * 60 + entryTime.minute) {
                      setDialogState(() {
                        errorMessage =
                            "L'uscita deve essere successiva all'entrata.";
                      });
                      return;
                    }

                    try {
                      if (existing == null) {
                        await DatabaseService.instance.insertWorkDay(
                          WorkDay(
                            date: selectedDate,
                            startTime: start,
                            endTime: end,
                            breakMinutes: parsedBreak,
                            workedMinutes: 0,
                          ),
                        );
                      } else if (existing.isHoliday) {
                        await DatabaseService.instance
                            .convertHolidayToWorkDay(
                          id: existing.id!,
                          startTime: start,
                          endTime: end,
                          breakMinutes: parsedBreak,
                        );
                      } else {
                        await DatabaseService.instance.updateWorkDay(
                          id: existing.id!,
                          date: selectedDate,
                          startTime: start,
                          endTime: end,
                          breakMinutes: parsedBreak,
                        );
                      }

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, true);
                      }
                    } catch (error) {
                      setDialogState(() {
                        errorMessage = error
                            .toString()
                            .replaceFirst('Bad state: ', '');
                      });
                    }
                  },
                  child: const Text('Salva'),
                ),
              ],
            );
          },
        );
      },
    );

    // Il controller viene eliminato dopo la chiusura del dialogo.
    breakController.dispose();

    if (result == true) {
      await _loadDays();
      _showMessage('Giornata lavorativa salvata!');
    }
  }

  Future<void> _saveHoliday(WorkDay day) async {
    try {
      if (day.id == null) {
        await DatabaseService.instance.insertHolidayDay(day.date);
      } else {
        await DatabaseService.instance.convertWorkDayToHoliday(
          day.id!,
        );
      }

      await _loadDays();

      if (!mounted) return;

      _showMessage('Giornata registrata come ferie!');
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Bad state: ', ''),
        error: true,
      );
    }
  }

  Future<void> _showHolidayRange() async {
    final today = DateTime.now();

    DateTime? pickedStartDate;
    DateTime? pickedEndDate;

    pickedStartDate = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Seleziona il primo giorno di ferie',
      cancelText: 'Annulla',
      confirmText: 'Continua',
    );

    if (pickedStartDate == null || !mounted) return;

    pickedEndDate = await showDatePicker(
      context: context,
      initialDate: pickedStartDate,
      firstDate: pickedStartDate,
      lastDate: DateTime(2100),
      helpText: 'Seleziona l’ultimo giorno di ferie',
      cancelText: 'Annulla',
      confirmText: 'Conferma',
    );

    if (pickedEndDate == null || !mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Conferma ferie'),
        content: Text(
          'Vuoi registrare ferie dal '
          '${_dateToString(pickedStartDate!)} '
          'al ${_dateToString(pickedEndDate!)}?\n\n'
          'Saranno inclusi tutti i giorni, '
          'anche sabati e domeniche.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Conferma'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final inserted =
          await DatabaseService.instance.insertHolidayRange(
        startDate: pickedStartDate,
        endDate: pickedEndDate,
      );

      await _loadDays();

      if (!mounted) return;

      _showMessage(
        'Registrate $inserted giornate di ferie!',
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Bad state: ', ''),
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: appGreen),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 45,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              const Text(
                'Errore nel caricamento del riepilogo',
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  setState(() => _isLoading = true);
                  _loadDays();
                },
                child: const Text('Riprova'),
              ),
            ],
          ),
        ),
      );
    }

    final mondays = _weekMondays;

    return SafeArea(
      child: RefreshIndicator(
        color: appGreen,
        onRefresh: _loadDays,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            const AppHeader(
              title: 'Riepilogo mensile',
              subtitle: 'Controlla le tue ore lavorative',
            ),

            const SizedBox(height: 25),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(
                      Icons.chevron_left,
                      color: appGreen,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      _formattedMonth,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: appText,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _changeMonth(1),
                    icon: const Icon(
                      Icons.chevron_right,
                      color: appGreen,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            SummaryCard(
              title: 'Ore totali',
              value: _formatDuration(_totalMinutes),
              subtitle: 'Ore lavorate nel mese',
              icon: Icons.access_time,
            ),

            const SizedBox(height: 12),

            SummaryCard(
              title: 'Straordinari',
              value: _formatDuration(_totalOvertimeMinutes),
              subtitle: 'Straordinari accumulati nel mese',
              icon: Icons.more_time,
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: SummaryCard(
                    title: 'Giornate',
                    value: '$_totalDays',
                    subtitle: 'Giorni lavorati',
                    icon: Icons.calendar_today,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryCard(
                    title: 'Media',
                    value: _formatDuration(_averageMinutes),
                    subtitle: 'Al giorno lavorato',
                    icon: Icons.trending_up,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            SummaryCard(
              title: 'Ferie',
              value: '$_holidayDays',
              subtitle: 'Giornate di ferie nel mese',
              icon: Icons.beach_access,
            ),

            const SizedBox(height: 28),

            const SectionTitle(
              title: 'Andamento settimanale',
            ),

            const SizedBox(height: 15),

            ...mondays.asMap().entries.map((entry) {
              final index = entry.key;
              final monday = entry.value;
              final weekDays = _daysForWeek(monday);

              final minutes = weekDays.fold<int>(
                0,
                (total, item) =>
                    total +
                    (item.shift.isHoliday
                        ? 0
                        : item.shift.workedMinutes),
              );

              final overtimeMinutes = weekDays.fold<int>(
                0,
                (total, item) =>
                    total +
                    (item.shift.isHoliday
                        ? 0
                        : item.shift.overtimeMinutes),
              );

              final holidayCount = weekDays
                  .where((item) => item.shift.isHoliday)
                  .length;

              final progress =
                  (minutes / 2400).clamp(0.0, 1.0);

              final key =
                  monday.millisecondsSinceEpoch ~/ 1000;

              final isExpanded = _expandedWeeks.contains(key);

              final firstDayOfMonth = DateTime(
                _selectedMonth.year,
                _selectedMonth.month,
                1,
              );

              final lastDayOfMonth = DateTime(
                _selectedMonth.year,
                _selectedMonth.month + 1,
                0,
              );

              final startDay =
                  monday.isBefore(firstDayOfMonth)
                      ? 1
                      : monday.day;

              final sunday = monday.add(
                const Duration(days: 6),
              );

              final endDay =
                  sunday.isAfter(lastDayOfMonth)
                      ? lastDayOfMonth.day
                      : sunday.day;

              final range = '$startDay-$endDay';

              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => _toggleWeek(monday),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 4,
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Row(
                                    children: [
                                      Icon(
                                        isExpanded
                                            ? Icons.keyboard_arrow_down
                                            : Icons.keyboard_arrow_right,
                                        color: appGreen,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Settimana ${index + 1} ($range)',
                                          style: const TextStyle(
                                            color: appText,
                                            fontWeight:
                                                FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  _formatDuration(minutes),
                                  style: const TextStyle(
                                    color: appGreen,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),

                            if (overtimeMinutes > 0) ...[
                              const SizedBox(height: 5),
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 30),
                                child: Text(
                                  'Straordinari: '
                                  '${_formatDuration(overtimeMinutes)}',
                                  style: const TextStyle(
                                    color: Colors.deepOrange,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],

                            if (holidayCount > 0) ...[
                              const SizedBox(height: 5),
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 30),
                                child: Text(
                                  'Ferie: $holidayCount',
                                  style: const TextStyle(
                                    color: Colors.teal,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 9),

                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(20),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 10,
                                backgroundColor:
                                    const Color(0xFFE2EAE5),
                                valueColor:
                                    const AlwaysStoppedAnimation<Color>(
                                  appGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: Container(
                        margin: const EdgeInsets.only(top: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7F6),
                          borderRadius:
                              BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: weekDays.map((item) {
                            final day = item.date;
                            final shift = item.shift;

                            final hasRecord = shift.id != null;

                            final hasWork = hasRecord &&
                                !shift.isHoliday &&
                                shift.workedMinutes > 0;

                            final isHoliday = shift.isHoliday;

                            final comment = hasRecord
                                ? _comments[shift.id.toString()]
                                : null;

                            return InkWell(
                              onTap: () => _manageDay(item),
                              borderRadius:
                                  BorderRadius.circular(10),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 4,
                                ),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 65,
                                      child: Text(
                                        _formatDate(day),
                                        style: const TextStyle(
                                          color: appText,
                                          fontWeight:
                                              FontWeight.w500,
                                        ),
                                      ),
                                    ),

                                    Expanded(
                                      child: isHoliday
                                          ? const Text(
                                              'FERIE',
                                              style: TextStyle(
                                                color: Colors.teal,
                                                fontSize: 13,
                                                fontWeight:
                                                    FontWeight.bold,
                                              ),
                                            )
                                          : hasWork
                                              ? Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      '${shift.startTime} - '
                                                      '${shift.endTime}',
                                                      style:
                                                          const TextStyle(
                                                        color: appText,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                    if (comment != null &&
                                                        comment.isNotEmpty) ...[
                                                      const SizedBox(height: 3),
                                                      Text(
                                                        comment,
                                                        maxLines: 2,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                        style:
                                                            const TextStyle(
                                                          color: appGrey,
                                                          fontSize: 11,
                                                          fontStyle:
                                                              FontStyle.italic,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                )
                                              : const Text(
                                                  'Aggiungi giornata',
                                                  style: TextStyle(
                                                    color: appGrey,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                    ),

                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        if (hasWork)
                                          Text(
                                            _formatDuration(
                                              shift.workedMinutes,
                                            ),
                                            style: const TextStyle(
                                              color: appGreen,
                                              fontWeight:
                                                  FontWeight.bold,
                                            ),
                                          )
                                        else if (isHoliday)
                                          const Icon(
                                            Icons.beach_access,
                                            color: Colors.teal,
                                            size: 19,
                                          )
                                        else
                                          const Icon(
                                            Icons.add_circle_outline,
                                            color: appGreen,
                                            size: 19,
                                          ),

                                        if (hasWork &&
                                            !shift.isInProgress &&
                                            shift.overtimeMinutes > 0)
                                          Text(
                                            '+${_formatDuration(shift.overtimeMinutes)}',
                                            style: const TextStyle(
                                              color: Colors.deepOrange,
                                              fontSize: 11,
                                              fontWeight:
                                                  FontWeight.bold,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      crossFadeState: isExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration:
                          const Duration(milliseconds: 250),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F1EC),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: appGreen,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tocca una settimana per vedere i giorni. '
                      'Tocca un giorno per aggiungere o modificare '
                      'il lavoro, registrare le ferie, aggiungere '
                      'un commento oppure eliminare una registrazione. '
                      'Gli straordinari sono indicati in arancione.',
                      style: TextStyle(
                        color: appText,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayWithShift {
  final DateTime date;
  final WorkDay shift;

  const _DayWithShift({
    required this.date,
    required this.shift,
  });
}

// Dialogo dedicato ai commenti.
// Il controller viene creato e distrutto insieme al dialogo.
class _CommentDialog extends StatefulWidget {
  final String dateLabel;
  final String initialComment;

  const _CommentDialog({
    required this.dateLabel,
    required this.initialComment,
  });

  @override
  State<_CommentDialog> createState() => _CommentDialogState();
}

class _CommentDialogState extends State<_CommentDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(
      text: widget.initialComment,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Commento del ${widget.dateLabel}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 4,
        maxLength: 500,
        decoration: const InputDecoration(
          hintText: 'Scrivi una nota su questa giornata...',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context, _controller.text);
          },
          child: const Text('Salva'),
        ),
      ],
    );
  }
}
