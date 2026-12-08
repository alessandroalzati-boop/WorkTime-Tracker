
import 'dart:async';

import 'package:flutter/material.dart';
import 'assistant_chat_screen.dart';
import '../models/work_day.dart';
import '../services/background_service.dart';
import '../services/database_services.dart';
import '../services/notification_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/summary_card.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateToTab;

  const HomeScreen({
    super.key,
    required this.onNavigateToTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  DateTime? _startTime;
  DateTime? _endTime;

  Timer? _timer;

  Duration _elapsed = Duration.zero;

  int _breakMinutes = 60;

  bool _isSaving = false;
  bool _isLoading = true;
  bool _isSettingHoliday = false;
  bool _isTodayHoliday = false;

  bool get _isWorking => _startTime != null && _endTime == null;

  // Apre la schermata di WorkTime Assistant.
  void _openAssistant() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssistantChatScreen(
          onNavigateToTab: widget.onNavigateToTab,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreActiveShift();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<WorkDay?> _getTodayRecord() async {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final days = await DatabaseService.instance.getAllWorkDays();

    for (final day in days) {
      if (day.date.year == today.year &&
          day.date.month == today.month &&
          day.date.day == today.day) {
        return day;
      }
    }

    return null;
  }

  void _showAlreadyRegisteredMessage(WorkDay existing) {
    final message = existing.isHoliday
        ? 'Oggi è già impostato come giorno di ferie!'
        : 'Oggi è già presente una giornata lavorativa. '
            'Puoi modificarla dal calendario.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  // Recupera gli orari di una giornata manuale.
  DateTime _parseRecordTime(DateTime date, String time) {
    final parts = time.split(':');

    return DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  // Ripristina il turno e controlla la registrazione di oggi.
  Future<void> _restoreActiveShift() async {
    try {
      final todayRecord = await _getTodayRecord();

      if (!mounted) return;

      setState(() {
        _isTodayHoliday =
            todayRecord != null && todayRecord.isHoliday;
      });

      final activeShift =
          await DatabaseService.instance.getActiveShift();

      if (!mounted) return;

      if (activeShift != null) {
        // Esiste un turno avviato con il timer.
        final start = DateTime.parse(
          activeShift['startDateTime'] as String,
        );

        final breakMinutes =
            activeShift['breakMinutes'] as int;

        setState(() {
          _startTime = start;
          _endTime = null;
          _breakMinutes = breakMinutes;
          _elapsed = DateTime.now().difference(start);
        });

        _startTimer();

        try {
          await NotificationService.programmaControlliTurno(
            inizioTurno: start,
          );
        } catch (error) {
          debugPrint('Errore ripristino notifiche: $error');
        }
      } else if (todayRecord != null && !todayRecord.isHoliday) {
        // Non c'è un timer attivo, ma esiste una giornata
        // lavorativa inserita manualmente.
        final start = _parseRecordTime(
          todayRecord.date,
          todayRecord.startTime,
        );

        final end = _parseRecordTime(
          todayRecord.date,
          todayRecord.endTime,
        );

        setState(() {
          _startTime = start;
          _endTime = end;
          _breakMinutes = todayRecord.breakMinutes;
          _elapsed = end.difference(start);
        });
      } else {
        final settings =
            await DatabaseService.instance.getWorkSettings();

        if (!mounted) return;

        setState(() {
          _breakMinutes = settings['breakMinutes'] as int;
        });
      }
    } catch (error) {
      debugPrint('Errore recupero turno: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateTimer(),
    );
  }

  void _updateTimer() {
    if (_startTime == null || _endTime != null || !mounted) {
      return;
    }

    setState(() {
      _elapsed = DateTime.now().difference(_startTime!);
    });
  }

  Future<void> _startWork() async {
    if (_isWorking || _isSaving || _isLoading) return;

    try {
      final start = DateTime.now();

      final alreadyExists =
          await DatabaseService.instance.hasWorkDayForDate(start);

      if (!mounted) return;

      if (alreadyExists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Esiste già una registrazione per oggi. '
              'Non puoi avviare un nuovo turno.',
            ),
            backgroundColor: Colors.red,
          ),
        );

        return;
      }

      final settings =
          await DatabaseService.instance.getWorkSettings();

      final breakMinutes = settings['breakMinutes'] as int;

      await DatabaseService.instance.saveActiveShift(
        startTime: start,
        breakMinutes: breakMinutes,
      );

      if (!mounted) return;

      setState(() {
        _startTime = start;
        _endTime = null;
        _elapsed = Duration.zero;
        _breakMinutes = breakMinutes;
        _isTodayHoliday = false;
      });

      _startTimer();

      try {
        await NotificationService.programmaControlliTurno(
          inizioTurno: start,
        );
      } catch (error) {
        debugPrint('Errore programmazione notifiche: $error');
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Errore avvio turno: '
            '${error.toString().replaceFirst('Bad state: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _setTodayAsHoliday() async {
    if (_isWorking ||
        _isSaving ||
        _isLoading ||
        _isSettingHoliday) {
      return;
    }

    try {
      final existing = await _getTodayRecord();

      if (!mounted) return;

      if (existing != null && existing.isHoliday) {
        setState(() {
          _isTodayHoliday = true;
        });

        _showAlreadyRegisteredMessage(existing);
        return;
      }

      final isConvertingWork = existing != null;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              isConvertingWork
                  ? 'Convertire in ferie?'
                  : 'Impostare oggi come ferie?',
            ),
            content: Text(
              isConvertingWork
                  ? 'La giornata lavorativa di oggi verrà convertita '
                      'in ferie. Gli orari e le ore lavorate registrate '
                      'verranno azzerati. Vuoi continuare?'
                  : 'La giornata di oggi verrà registrata come ferie. '
                      'Non verranno conteggiate ore lavorative.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Annulla'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: Text(
                  isConvertingWork
                      ? 'Conferma conversione'
                      : 'Conferma ferie',
                ),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      setState(() {
        _isSettingHoliday = true;
      });

      final latestRecord = await _getTodayRecord();

      if (!mounted) return;

      if (latestRecord != null && latestRecord.isHoliday) {
        setState(() {
          _isTodayHoliday = true;
        });

        _showAlreadyRegisteredMessage(latestRecord);
        return;
      }

      if (latestRecord != null) {
        await DatabaseService.instance.convertWorkDayToHoliday(
          latestRecord.id!,
        );
      } else {
        final now = DateTime.now();

        final today = DateTime(
          now.year,
          now.month,
          now.day,
        );

        await DatabaseService.instance.insertHolidayDay(today);
      }

      if (!mounted) return;

      setState(() {
        _isTodayHoliday = true;
        _startTime = null;
        _endTime = null;
        _elapsed = Duration.zero;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            latestRecord != null
                ? 'Giornata lavorativa convertita in ferie!'
                : 'Oggi è stato registrato come giorno di ferie!',
          ),
          backgroundColor: appGreen,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Errore durante l’inserimento delle ferie: $error',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSettingHoliday = false;
        });
      }
    }
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  int _calculateWorkedMinutes(Duration elapsed) {
    final rawMinutes = elapsed.inMinutes;

    if (rawMinutes <= _breakMinutes) return rawMinutes;

    return rawMinutes - _breakMinutes;
  }

  Future<void> _stopWork() async {
    if (!_isWorking || _startTime == null || _isSaving) return;

    final start = _startTime!;
    final end = DateTime.now();

    _timer?.cancel();

    final elapsed = end.difference(start);

    setState(() {
      _endTime = end;
      _elapsed = elapsed;
      _isSaving = true;
    });

    try {
      final workedMinutes = _calculateWorkedMinutes(elapsed);

      final workDay = WorkDay(
        date: DateTime(start.year, start.month, start.day),
        startTime: _formatTime(start),
        endTime: _formatTime(end),
        breakMinutes: _breakMinutes,
        workedMinutes: workedMinutes,
      );

      await DatabaseService.instance.completeActiveShift(workDay);

      try {
        await NotificationService.annullaControlliTurno();
      } catch (error) {
        debugPrint('Errore annullamento notifiche: $error');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Giornata lavorativa salvata!'),
          backgroundColor: appGreen,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _endTime = null);

      _startTimer();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore durante il salvataggio: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isWorking) {
      _updateTimer();
    }
  }

  String get _formattedTime {
    final hours = _elapsed.inHours;
    final minutes = _elapsed.inMinutes.remainder(60);
    final seconds = _elapsed.inSeconds.remainder(60);

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String get _startFormatted =>
      _startTime == null ? '--:--' : _formatTime(_startTime!);

  String get _endFormatted =>
      _endTime == null ? '--:--' : _formatTime(_endTime!);

  Duration get _workedTime {
    if (_isWorking) return _elapsed;

    return Duration(
      minutes: _calculateWorkedMinutes(_elapsed),
    );
  }

  String get _formattedWorkedTime {
    final hours = _workedTime.inHours;
    final minutes = _workedTime.inMinutes.remainder(60);

    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: appGreen),
      );
    }

    final dynamicColor =
        BackgroundService.instance.dominantColor;

    final isRunning = _isWorking;

    final actionColor = isRunning ? Colors.red : dynamicColor;
    final actionText = isRunning ? 'Termina turno' : 'Inizia turno';
    final actionIcon = isRunning ? Icons.stop : Icons.play_arrow;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(
              title: 'WorkTime',
              subtitle: 'La tua giornata lavorativa',
            ),

            const SizedBox(height: 28),

            const Text(
              'Buongiorno!',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: appText,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'Pronto per iniziare la giornata?',
              style: TextStyle(color: appGrey),
            ),

            const SizedBox(height: 25),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: dynamicColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Text(
                    'TEMPO DI LAVORO',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      letterSpacing: 1.2,
                    ),
                  ),

                  const SizedBox(height: 15),

                  Text(
                    _formattedTime,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    _isTodayHoliday
                        ? 'Oggi sei in ferie'
                        : _isWorking
                            ? 'Turno in corso'
                            : _endTime != null
                                ? 'Turno terminato'
                                : 'Nessun turno attivo',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ||
                              _isLoading ||
                              _isSettingHoliday ||
                              _isTodayHoliday
                          ? null
                          : _isWorking
                              ? _stopWork
                              : _startWork,
                      icon: Icon(actionIcon),
                      label: Text(
                        _isSaving
                            ? 'Salvataggio...'
                            : actionText,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: actionColor,
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isWorking ||
                              _isSaving ||
                              _isLoading ||
                              _isSettingHoliday
                          ? null
                          : _setTodayAsHoliday,
                      icon: const Icon(Icons.beach_access),
                      label: Text(
                        _isSettingHoliday
                            ? 'Controllo ferie...'
                            : _isTodayHoliday
                                ? 'Controlla ferie di oggi'
                                : 'Imposta oggi come ferie',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white54,
                        side: const BorderSide(
                          color: Colors.white70,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const SectionTitle(title: 'Riepilogo di oggi'),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: SummaryCard(
                    title: 'Entrata',
                    value: _isTodayHoliday ? 'Ferie' : _startFormatted,
                    subtitle: _isTodayHoliday
                        ? 'Giornata di ferie'
                        : 'Orario di ingresso',
                    icon: _isTodayHoliday
                        ? Icons.beach_access
                        : Icons.login,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: SummaryCard(
                    title: 'Uscita',
                    value: _isTodayHoliday ? 'Ferie' : _endFormatted,
                    subtitle: _isTodayHoliday
                        ? 'Nessuna uscita'
                        : 'Orario di uscita',
                    icon: Icons.logout,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            SummaryCard(
              title: 'Ore lavorate',
              value: _isTodayHoliday ? 'Ferie' : _formattedWorkedTime,
              subtitle: _isTodayHoliday
                  ? 'Nessuna ora lavorativa conteggiata'
                  : _isWorking
                      ? 'Tempo trascorso, pausa non ancora sottratta'
                      : 'Pausa di $_breakMinutes minuti esclusa',
              icon: _isTodayHoliday
                  ? Icons.beach_access
                  : Icons.access_time,
            ),

            // RIQUADRO WORKTIME ASSISTANT
            const SizedBox(height: 25),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: dynamicColor.withAlpha(70),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: dynamicColor.withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.smart_toy_outlined,
                          color: dynamicColor,
                          size: 28,
                        ),
                      ),

                      const SizedBox(width: 12),

                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WorkTime Assistant',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: appText,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Il tuo assistente personale',
                              style: TextStyle(
                                fontSize: 12,
                                color: appGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    'Hai bisogno di aiuto con WorkTime? '
                    'Chiedimi qualcosa!',
                    style: TextStyle(
                      color: appGrey,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 15),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openAssistant,
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('Apri assistente'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: dynamicColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const SectionTitle(title: 'Attività recente'),

            const SizedBox(height: 12),

            if (_isTodayHoliday)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.beach_access,
                      color: appGreen,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Oggi sei in ferie!',
                        style: TextStyle(
                          color: appText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      'Ferie',
                      style: TextStyle(
                        color: appGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              )
            else if (_startTime == null)
              const EmptyState(
                icon: Icons.work_outline,
                title: 'Nessuna attività',
                description:
                    'Le tue giornate lavorative appariranno qui.',
              )
            else
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.work_outline,
                      color: dynamicColor,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Text(
                        '$_startFormatted - $_endFormatted',
                        style: const TextStyle(
                          color: appText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    Text(
                      _isWorking ? 'In corso' : _formattedWorkedTime,
                      style: TextStyle(
                        color: dynamicColor,
                        fontWeight: FontWeight.bold,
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
