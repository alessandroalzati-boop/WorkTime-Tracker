
import 'package:flutter/material.dart';

import '../models/work_day.dart';
import '../services/database_services.dart';
import '../widgets/app_widgets.dart';

class WorkDetailsScreen extends StatefulWidget {
  final WorkDay day;

  const WorkDetailsScreen({super.key, required this.day});

  @override
  State<WorkDetailsScreen> createState() => _WorkDetailsScreenState();
}

class _WorkDetailsScreenState extends State<WorkDetailsScreen> {
  late WorkDay _day;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _day = widget.day;
  }

  // Converte "HH:mm" in TimeOfDay.
  TimeOfDay _parseTime(String time) {
    final parts = time.split(':');

    if (parts.length != 2) {
      return const TimeOfDay(hour: 9, minute: 0);
    }

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return const TimeOfDay(hour: 9, minute: 0);
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  // Converte TimeOfDay in "HH:mm".
  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  // Mostra un messaggio in basso.
  void _showMessage(String text, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: color,
      ),
    );
  }

  // Apre il selettore orario e salva la modifica.
  Future<void> _editTime({required bool isStart}) async {
    // Le giornate di ferie non possono modificare gli orari.
    if (_isSaving || _day.id == null || _day.isHoliday) return;

    final current = _parseTime(
      isStart ? _day.startTime : _day.endTime,
    );

    final picked = await showTimePicker(
      context: context,
      initialTime: current,
      helpText: isStart ? 'Orario di entrata' : 'Orario di uscita',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    final newStart = isStart ? _formatTime(picked) : _day.startTime;
    final newEnd = isStart ? _day.endTime : _formatTime(picked);

    final startMinutes = _toMinutes(newStart);
    final endMinutes = _toMinutes(newEnd);

    if (endMinutes <= startMinutes) {
      _showMessage(
        "L'uscita deve essere dopo l'entrata",
        color: Colors.red,
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final workedMinutes =
          await DatabaseService.instance.updateWorkDayTimes(
        id: _day.id!,
        startTime: newStart,
        endTime: newEnd,
      );

      if (!mounted) return;

      setState(() {
        _day = WorkDay(
          id: _day.id,
          date: _day.date,
          startTime: newStart,
          endTime: newEnd,
          breakMinutes: _day.breakMinutes,
          workedMinutes: workedMinutes,
          ordinaryWorkMinutes: _day.ordinaryWorkMinutes,
        );
      });

      _showMessage('Orario aggiornato!', color: appGreen);
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Errore durante il salvataggio: $error',
        color: Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // Converte "HH:mm" in minuti.
  int _toMinutes(String time) {
    final parts = time.split(':');

    if (parts.length != 2) return 0;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return 0;

    return hour * 60 + minute;
  }

  @override
  Widget build(BuildContext context) {
    final isHoliday = _day.isHoliday;

    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appBackground,
        title: Text(
          isHoliday ? 'Dettaglio ferie' : 'Dettaglio turno',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: appGreen,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Icon(
                  isHoliday
                      ? Icons.beach_access
                      : Icons.check_circle_outline,
                  color: Colors.white,
                  size: 38,
                ),

                const SizedBox(height: 12),

                Text(
                  isHoliday
                      ? 'Giornata di ferie'
                      : 'Giornata completata',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  isHoliday ? 'FERIE' : _day.formattedHours,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  _day.formattedDate,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          Text(
            isHoliday ? 'Informazioni ferie' : 'Informazioni turno',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: appText,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            isHoliday
                ? 'Questa giornata è registrata come ferie.'
                : 'Tocca entrata o uscita per modificarle',
            style: const TextStyle(
              color: appGrey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 15),

          if (isHoliday) ...[
            const _DetailRow(
              icon: Icons.beach_access,
              title: 'Tipo di giornata',
              value: 'Ferie',
            ),

            const _DetailRow(
              icon: Icons.access_time,
              title: 'Ore lavorate',
              value: '0h 00m',
            ),
          ] else ...[
            _DetailRow(
              icon: Icons.login,
              title: 'Entrata',
              value: _day.startTime,
              editable: true,
              onTap: () => _editTime(isStart: true),
            ),

            _DetailRow(
              icon: Icons.logout,
              title: 'Uscita',
              value: _day.endTime,
              editable: true,
              onTap: () => _editTime(isStart: false),
            ),

            _DetailRow(
              icon: Icons.coffee_outlined,
              title: 'Pausa',
              value: '${_day.breakMinutes} minuti',
            ),

            _DetailRow(
              icon: Icons.access_time,
              title: 'Tempo lavorato',
              value: _day.formattedHours,
            ),

            _DetailRow(
              icon: Icons.trending_up,
              title: 'Straordinari',
              value: _day.formattedOvertime,
              valueColor: Colors.deepOrange,
              iconColor: Colors.deepOrange,
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color iconColor;
  final Color valueColor;
  final bool editable;
  final VoidCallback? onTap;

  const _DetailRow({
    required this.icon,
    required this.title,
    required this.value,
    this.iconColor = appGreen,
    this.valueColor = appText,
    this.editable = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: editable ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 23),

                const SizedBox(width: 14),

                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: appText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                  ),
                ),

                if (editable) ...[
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.edit_outlined,
                    color: appGreen,
                    size: 20,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
