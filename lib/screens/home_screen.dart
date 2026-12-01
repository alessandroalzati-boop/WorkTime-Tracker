import 'dart:async';

import 'package:flutter/material.dart';

import '../models/work_day.dart';
import '../services/background_service.dart';
import '../services/database_services.dart';
import '../services/notification_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/summary_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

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

  bool get _isWorking => _startTime != null && _endTime == null;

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

  Future<void> _restoreActiveShift() async {
    try {
      final activeShift = await DatabaseService.instance.getActiveShift();
      if (!mounted) return;

      if (activeShift != null) {
        final start = DateTime.parse(activeShift['startDateTime'] as String);
        final breakMinutes = activeShift['breakMinutes'] as int;

        setState(() {
          _startTime = start;
          _endTime = null;
          _breakMinutes = breakMinutes;
          _elapsed = DateTime.now().difference(start);
        });

        _startTimer();
        try {
          await NotificationService.programmaControlliTurno(inizioTurno: start);
        } catch (error) {
          debugPrint('Errore ripristino notifiche: $error');
        }
      } else {
        final settings = await DatabaseService.instance.getWorkSettings();
        if (!mounted) return;
        setState(() {
          _breakMinutes = settings['breakMinutes'] as int;
        });
      }
    } catch (error) {
      debugPrint('Errore recupero turno: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateTimer());
  }

  void _updateTimer() {
    if (_startTime == null || _endTime != null || !mounted) return;
    setState(() {
      _elapsed = DateTime.now().difference(_startTime!);
    });
  }

  Future<void> _startWork() async {
    if (_isWorking || _isSaving || _isLoading) return;

    try {
      final settings = await DatabaseService.instance.getWorkSettings();
      final breakMinutes = settings['breakMinutes'] as int;
      final start = DateTime.now();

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
      });

      _startTimer();

      try {
        await NotificationService.programmaControlliTurno(inizioTurno: start);
      } catch (error) {
        debugPrint('Errore programmazione notifiche: $error');
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore avvio turno: $error')),
      );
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
      if (mounted) setState(() => _isSaving = false);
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

  String get _startFormatted => _startTime == null ? '--:--' : _formatTime(_startTime!);
  String get _endFormatted => _endTime == null ? '--:--' : _formatTime(_endTime!);

  Duration get _workedTime {
    if (_isWorking) return _elapsed;
    return Duration(minutes: _calculateWorkedMinutes(_elapsed));
  }

  String get _formattedWorkedTime {
    final hours = _workedTime.inHours;
    final minutes = _workedTime.inMinutes.remainder(60);
    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: appGreen));
    }

    // Colore dinamico estratto dallo sfondo
    final dynamicColor = BackgroundService.instance.dominantColor;
    final isRunning = _isWorking;
    
    // Se stai lavorando, il pulsante è rosso. Altrimenti usa il colore dinamico.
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

            // CARD PRINCIPALE DEL TIMER (col colore dinamico)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: dynamicColor, // Usa il colore dinamico!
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
                    _isWorking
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

                  // PULSANTE (dimensione originale, con colore dinamico)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving || _isLoading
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
                        foregroundColor: actionColor, // Il testo prende il colore dinamico
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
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
                    value: _startFormatted,
                    subtitle: 'Orario di ingresso',
                    icon: Icons.login,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: SummaryCard(
                    title: 'Uscita',
                    value: _endFormatted,
                    subtitle: 'Orario di uscita',
                    icon: Icons.logout,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            SummaryCard(
              title: 'Ore lavorate',
              value: _formattedWorkedTime,
              subtitle: _isWorking
                  ? 'Tempo trascorso, pausa non ancora sottratta'
                  : 'Pausa di $_breakMinutes minuti esclusa',
              icon: Icons.access_time,
            ),

            const SizedBox(height: 25),

            const SectionTitle(title: 'Attività recente'),

            const SizedBox(height: 12),

            if (_startTime == null)
              const EmptyState(
                icon: Icons.work_outline,
                title: 'Nessuna attività',
                description: 'Le tue giornate lavorative appariranno qui.',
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
                      color: dynamicColor, // Icona dinamica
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
                        color: dynamicColor, // Testo dinamico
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