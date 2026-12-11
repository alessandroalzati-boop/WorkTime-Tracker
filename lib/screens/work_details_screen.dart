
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

  Future<void> _loadComment() async {
    if (_day.id == null) {
      setState(() => _isLoadingComment = false);
      return;
    }

    try {
      final comments = await CommentsService.instance.getAllComments();

      if (!mounted) return;

      setState(() {
        _comment = comments[_day.id.toString()] ?? '';
        _isLoadingComment = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoadingComment = false);
      _showMessage('Errore durante il caricamento del commento');
    }
  }

  Future<void> _editComment() async {
    if (_day.id == null) return;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _CommentEditorDialog(
        initialComment: _comment,
      ),
    );

    if (result == null || !mounted) return;

    if (result.isEmpty) {
      _showMessage('Scrivi un commento prima di salvare');
      return;
    }

    try {
      await CommentsService.instance.saveComment(_day.id!, result);

      if (!mounted) return;

      setState(() => _comment = result);
      _showMessage('Commento salvato!');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Errore durante il salvataggio del commento: $error');
    }
  }

  Future<void> _deleteComment() async {
    if (_day.id == null || _comment.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare il commento?'),
        content: const Text('Vuoi davvero eliminare questo commento?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await CommentsService.instance.deleteComment(_day.id!);

      if (!mounted) return;

      setState(() => _comment = '');
      _showMessage('Commento eliminato');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Errore durante l’eliminazione: $error');
    }
  }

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

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  void _showMessage(String text) {
    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: colors.inverseSurface,
      ),
    );
  }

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

    if (_toMinutes(newEnd) <= _toMinutes(newStart)) {
      _showMessage("L'uscita deve essere dopo l'entrata");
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

      _showMessage('Orario aggiornato!');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Errore durante il salvataggio: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isHoliday = _day.isHoliday;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: colors.onSurface,
        title: Text(
          isHoliday ? 'Dettaglio ferie' : 'Dettaglio turno',
          style: TextStyle(color: colors.onSurface),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Icon(
                  isHoliday ? Icons.beach_access : Icons.check_circle_outline,
                  color: colors.onPrimary,
                  size: 38,
                ),
                const SizedBox(height: 12),
                Text(
                  isHoliday ? 'Giornata di ferie' : 'Giornata completata',
                  style: TextStyle(
                    color: colors.onPrimary.withAlpha(190),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isHoliday ? 'FERIE' : _day.formattedHours,
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _day.formattedDate,
                  style: TextStyle(
                    color: colors.onPrimary.withAlpha(190),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          Text(
            isHoliday ? 'Informazioni ferie' : 'Informazioni turno',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            isHoliday
                ? 'Questa giornata è registrata come ferie.'
                : 'Tocca entrata o uscita per modificarle',
            style: TextStyle(
              color: colors.onSurfaceVariant,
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
              valueColor: colors.tertiary,
              iconColor: colors.tertiary,
            ),
          ],

          const SizedBox(height: 25),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Commento',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              TextButton.icon(
                onPressed: _isLoadingComment ? null : _editComment,
                icon: Icon(
                  _comment.isEmpty
                      ? Icons.add_comment_outlined
                      : Icons.edit_outlined,
                ),
                label: Text(_comment.isEmpty ? 'Aggiungi' : 'Modifica'),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: _isLoadingComment
                ? Center(
                    child: CircularProgressIndicator(
                      color: colors.primary,
                    ),
                  )
                : _comment.isEmpty
                    ? Row(
                        children: [
                          Icon(
                            Icons.comment_outlined,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Nessun commento presente. '
                              'Puoi aggiungerne uno.',
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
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
                              Icon(
                                Icons.comment,
                                color: colors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Nota della giornata',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: colors.onSurface,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: _deleteComment,
                                tooltip: 'Elimina commento',
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: colors.error,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _comment,
                            style: TextStyle(
                              color: colors.onSurface,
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

class _CommentEditorDialog extends StatefulWidget {
  final String initialComment;

  const _CommentEditorDialog({
    required this.initialComment,
  });

  @override
  State<_CommentEditorDialog> createState() =>
      _CommentEditorDialogState();
}

class _CommentEditorDialogState extends State<_CommentEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialComment);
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
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, _controller.text.trim());
          },
          child: const Text('Salva'),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color? iconColor;
  final Color? valueColor;
  final bool editable;
  final VoidCallback? onTap;

  const _DetailRow({
    required this.icon,
    required this.title,
    required this.value,
    this.iconColor,
    this.valueColor,
    this.editable = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: editable ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: iconColor ?? colors.primary,
                  size: 23,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: valueColor ?? colors.onSurface,
                  ),
                ),
                if (editable) ...[
                  const SizedBox(width: 10),
                  Icon(
                    Icons.edit_outlined,
                    color: colors.primary,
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
