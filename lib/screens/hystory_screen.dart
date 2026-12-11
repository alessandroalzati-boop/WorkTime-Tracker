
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
  bool _isLoading = true;

  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _loadDays();

    // Aggiorna la cronologia periodicamente.
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _loadDays(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Carica tutte le giornate dal database.
  Future<void> _loadDays() async {
    try {
      final days = await DatabaseService.instance.getAllWorkDays();

      if (!mounted) return;

      setState(() {
        _days = days;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  // Elimina una giornata lavorativa.
  Future<void> _deleteDay(WorkDay day) async {
    if (day.id == null) return;

    final colors = Theme.of(context).colorScheme;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare la giornata?'),
        content: const Text(
          'Vuoi davvero eliminare questa giornata dalla cronologia?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Elimina',
              style: TextStyle(color: colors.error),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await DatabaseService.instance.deleteWorkDay(day.id!);

      if (!mounted) return;

      await _loadDays();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Giornata eliminata'),
          backgroundColor: colors.primary,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore durante l’eliminazione: $error'),
          backgroundColor: colors.error,
        ),
      );
    }
  }

  // Apre la schermata separata con i dettagli della giornata.
  Future<void> _openDetails(WorkDay day) async {
    if (day.isInProgress) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WorkDetailsScreen(day: day),
      ),
    );

    if (mounted) {
      await _loadDays();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,

      appBar: AppBar(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        title: Text(
          'Cronologia',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
      ),

      body: RefreshIndicator(
        color: colors.primary,
        onRefresh: _loadDays,
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : _days.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 180),
                      Icon(
                        Icons.history,
                        size: 65,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 15),
                      Center(
                        child: Text(
                          'Nessuna giornata registrata',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        '${_days.length} giornate registrate',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 18),

                      ..._days.map(
                        (day) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _HistoryItem(
                            day: day,
                            onTap: () => _openDetails(day),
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

// SINGOLA GIORNATA DELLA CRONOLOGIA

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
    final colors = Theme.of(context).colorScheme;

    final isHoliday = day.isHoliday;
    final isInProgress = day.isInProgress;

    final iconColor = isHoliday
        ? Colors.orange
        : colors.primary;

    final iconBackground = iconColor.withValues(alpha: 0.12);

    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              // ICONA DELLA GIORNATA
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isHoliday
                      ? Icons.beach_access
                      : Icons.work_outline,
                  color: iconColor,
                  size: 25,
                ),
              ),

              const SizedBox(width: 14),

              // INFORMAZIONI DELLA GIORNATA
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day.formattedDate,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      isHoliday
                          ? 'Ferie'
                          : isInProgress
                              ? 'Turno in corso'
                              : '${day.startTime} - ${day.endTime}',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      isHoliday
                          ? 'Giornata di ferie'
                          : isInProgress
                              ? 'In lavorazione'
                              : 'Pausa: ${day.breakMinutes} minuti',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // ORE E PULSANTE ELIMINAZIONE
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    isHoliday ? 'FERIE' : day.formattedHours,
                    style: TextStyle(
                      color: isHoliday
                          ? Colors.orange
                          : colors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (day.overtimeMinutes > 0 && !isHoliday)
                        const Icon(
                          Icons.trending_up,
                          color: Colors.deepOrange,
                          size: 17,
                        ),

                      IconButton(
                        onPressed: onDelete,
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                          size: 21,
                        ),
                        tooltip: 'Elimina giornata',
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.only(left: 8),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(width: 5),

              Icon(
                Icons.chevron_right,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
