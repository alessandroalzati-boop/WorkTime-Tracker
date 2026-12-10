
import 'package:flutter/material.dart';

import '../models/work_day.dart';
import '../services/database_services.dart';
import '../services/comments_service.dart';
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
  bool _isLoadingComment = true;

  String _comment = '';

  @override
  void initState() {
    super.initState();
    _day = widget.day;
    _loadComment();
  }

  // Carica il commento associato alla giornata.
  Future<void> _loadComment() async {
    if (_day.id == null) {
      setState(() => _isLoadingComment = false);
      return;
    }

    try {
      final comments =
          await CommentsService.instance.getAllComments();

      if (!mounted) return;

      setState(() {
        _comment = comments[_day.id.toString()] ?? '';
        _isLoadingComment = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoadingComment = false);

      _showMessage(
        'Errore durante il caricamento del commento',
        color: Colors.red,
      );
    }
  }

  // Aggiunge o modifica il commento.
  Future<void> _editComment() async {
    if (_day.id == null) return;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return _CommentEditorDialog(
          initialComment: _comment,
        );
      },
    );

    if (result == null || !mounted) return;

    if (result.isEmpty) {
      _showMessage(
        'Scrivi un commento prima di salvare',
        color: Colors.orange,
      );
      return;
    }

    try {
      await CommentsService.instance.saveComment(
        _day.id!,
        result,
      );

      if (!mounted) return;

      setState(() {
        _comment = result;
      });

      _showMessage(
        'Commento salvato!',
        color: appGreen,
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Errore durante il salvataggio del commento: $error',
        color: Colors.red,
      );
    }
  }

  // Elimina il commento della giornata.
  Future<void> _deleteComment() async {
    if (_day.id == null || _comment.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare il commento?'),
        content: const Text(
          'Vuoi davvero eliminare questo commento?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Elimina',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await CommentsService.instance.deleteComment(_day.id!);

      if (!mounted) return;

      setState(() {
        _comment = '';
      });

      _showMessage(
        'Commento eliminato',
        color: appGreen,
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Errore durante l’eliminazione: $error',
        color: Colors.red,
      );
    }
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

          const SizedBox(height: 25),

          // Sezione commento condivisa con la schermata Mensile.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Commento',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: appText,
                ),
              ),
              TextButton.icon(
                onPressed: _isLoadingComment ? null : _editComment,
                icon: Icon(
                  _comment.isEmpty
                      ? Icons.add_comment_outlined
                      : Icons.edit_outlined,
                ),
                label: Text(
                  _comment.isEmpty ? 'Aggiungi' : 'Modifica',
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: _isLoadingComment
                ? const Center(
                    child: CircularProgressIndicator(
                      color: appGreen,
                    ),
                  )
                : _comment.isEmpty
                    ? const Row(
                        children: [
                          Icon(
                            Icons.comment_outlined,
                            color: appGrey,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Nessun commento presente. '
                              'Puoi aggiungerne uno.',
                              style: TextStyle(
                                color: appGrey,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.comment,
                                color: appGreen,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Nota della giornata',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: appText,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: _deleteComment,
                                tooltip: 'Elimina commento',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _comment,
                            style: const TextStyle(
                              color: appText,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

// Finestra separata per aggiungere o modificare un commento.
class _CommentEditorDialog extends StatefulWidget {
  final String initialComment;

  const _CommentEditorDialog({
    required this.initialComment,
  });

  @override
  State<_CommentEditorDialog> createState() =>
      _CommentEditorDialogState();
}

class _CommentEditorDialogState
    extends State<_CommentEditorDialog> {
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
      title: Text(
        widget.initialComment.isEmpty
            ? 'Aggiungi commento'
            : 'Modifica commento',
      ),
      content: TextField(
        controller: _controller,
        maxLines: 5,
        maxLength: 500,
        decoration: const InputDecoration(
          hintText: 'Scrivi un commento per questa giornata...',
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
        ElevatedButton(
          onPressed: () {
            Navigator.pop(
              context,
              _controller.text.trim(),
            );
          },
          child: const Text('Salva'),
        ),
      ],
    );
  }
}

// Riga delle informazioni del turno.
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
