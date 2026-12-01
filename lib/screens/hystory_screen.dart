import 'dart:async';

import 'package:flutter/material.dart';

import '../models/work_day.dart';
import '../services/database_services.dart';
import '../widgets/app_widgets.dart';
import 'work_details_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<WorkDay> _days = [];

  Timer? _refreshTimer;

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    _loadDays();

    // Aggiorna lo storico ogni secondo.
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _loadDays(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  // Recupera le giornate dal database.
  Future<void> _loadDays() async {
    try {
      final days = await DatabaseService.instance.getAllWorkDays();

      if (!mounted) return;

      setState(() {
        _days = days;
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

  Future<void> _refreshDays() async {
    await _loadDays();
  }

  Future<void> _deleteDay(WorkDay day) async {
    if (day.id == null || day.isInProgress) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminare la giornata?'),
          content: Text(
            'Vuoi eliminare la giornata del ${day.formattedDate}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Elimina'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await DatabaseService.instance.deleteWorkDay(day.id!);

    if (!mounted) return;

    await _loadDays();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Giornata eliminata correttamente'),
      ),
    );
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
              const Text('Errore nel caricamento dello storico'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                  });
                  _loadDays();
                },
                child: const Text('Riprova'),
              ),
            ],
          ),
        ),
      );
    }

    final totalDays = _days.length;

    return SafeArea(
      child: RefreshIndicator(
        color: appGreen,
        onRefresh: _refreshDays,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            const AppHeader(
              title: 'Storico',
              subtitle: 'Tutte le tue giornate lavorative',
            ),

            const SizedBox(height: 25),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: appGreen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Giornate registrate',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$totalDays ${totalDays == 1 ? 'giornata' : 'giornate'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionTitle(title: 'Giornate lavorative'),
                IconButton(
                  onPressed: _loadDays,
                  icon: const Icon(Icons.refresh, color: appGreen),
                  tooltip: 'Aggiorna storico',
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (_days.isEmpty)
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.work_history_outlined,
                      size: 48,
                      color: appGrey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Nessuna giornata registrata',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: appText,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Quando inizierai a lavorare, '
                      'la tua giornata apparirà qui.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: appGrey),
                    ),
                  ],
                ),
              )
            else
              ..._days.map(
                (day) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _HistoryItem(
                    day: day,
                    onTap: () async {
                      if (day.isInProgress) return;

                      // Apre il dettaglio e ASPETTA che l'utente torni indietro
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WorkDetailsScreen(day: day),
                        ),
                      );

                      // Appena tornato indietro, ricarica i dati dal database
                      if (mounted) {
                        await _loadDays();
                      }
                    },
                    onDelete: () => _deleteDay(day),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final WorkDay day;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _HistoryItem({
    required this.day,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F1EC),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  day.isInProgress
                      ? Icons.timer_outlined
                      : Icons.work_outline,
                  color: appGreen,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day.formattedDate,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: appText,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${day.startTime} - ${day.endTime}',
                      style: const TextStyle(
                        color: appGrey,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pausa: ${day.breakMinutes} minuti',
                      style: const TextStyle(
                        color: appGrey,
                        fontSize: 12,
                      ),
                    ),

                    // Mostra gli straordinari solo se presenti.
                    if (!day.isInProgress &&
                        day.overtimeMinutes > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Straordinari: ${day.formattedOvertime}',
                        style: const TextStyle(
                          color: Colors.deepOrange,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    day.formattedHours,
                    style: const TextStyle(
                      color: appGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),

                  if (day.isInProgress)
                    const Text(
                      'In corso',
                      style: TextStyle(
                        color: appGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else
                    const Icon(
                      Icons.chevron_right,
                      color: appGrey,
                    ),
                ],
              ),

              if (!day.isInProgress)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                  tooltip: 'Elimina giornata',
                ),
            ],
          ),
        ),
      ),
    );
  }
}