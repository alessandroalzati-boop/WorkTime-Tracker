import 'package:flutter/material.dart';

import '../services/database_services.dart';
import '../widgets/app_widgets.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  TimeOfDay _entryTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _exitTime = const TimeOfDay(hour: 17, minute: 0);

  double _breakMinutes = 60;

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // Carica le impostazioni dal database.
  Future<void> _loadSettings() async {
    try {
      final settings = await DatabaseService.instance.getWorkSettings();

      if (!mounted) return;

      setState(() {
        _entryTime = _parseTime(settings['entryTime'] as String);
        _exitTime = _parseTime(settings['exitTime'] as String);
        _breakMinutes = (settings['breakMinutes'] as int).toDouble();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Errore nel caricamento: $error')));
    }
  }

  // Converte una stringa HH:mm in TimeOfDay.
  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');

    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  // Apre il selettore dell'orario.
  Future<void> _selectTime(bool isEntry) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isEntry ? _entryTime : _exitTime,
    );

    if (selected != null) {
      setState(() {
        if (isEntry) {
          _entryTime = selected;
        } else {
          _exitTime = selected;
        }
      });
    }
  }

  // Formatta l'orario.
  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  // Salva le impostazioni in SQLite.
  Future<void> _saveSettings() async {
    setState(() {
      _isSaving = true;
    });

    try {
      await DatabaseService.instance.saveWorkSettings(
        entryTime: _formatTime(_entryTime),
        exitTime: _formatTime(_exitTime),
        breakMinutes: _breakMinutes.toInt(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impostazioni salvate correttamente!'),
          backgroundColor: appGreen,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore durante il salvataggio: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: appBackground,
        body: Center(child: CircularProgressIndicator(color: appGreen)),
      );
    }

    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appBackground,
        title: const Text('Orario di lavoro'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Configura il tuo turno',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: appText,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Imposta gli orari che utilizzi abitualmente.',
            style: TextStyle(color: appGrey),
          ),

          const SizedBox(height: 25),

          _TimeSettingCard(
            title: 'Orario di entrata',
            time: _formatTime(_entryTime),
            icon: Icons.login,
            onTap: () => _selectTime(true),
          ),

          const SizedBox(height: 15),

          _TimeSettingCard(
            title: 'Orario di uscita',
            time: _formatTime(_exitTime),
            icon: Icons.logout,
            onTap: () => _selectTime(false),
          ),

          const SizedBox(height: 25),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.coffee_outlined, color: appGreen),
                    SizedBox(width: 10),
                    Text(
                      'Durata della pausa',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: appText,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                Text(
                  '${_breakMinutes.toInt()} minuti',
                  style: const TextStyle(
                    fontSize: 22,
                    color: appGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Slider(
                  value: _breakMinutes,
                  min: 0,
                  max: 120,
                  divisions: 12,
                  activeColor: appGreen,
                  label: '${_breakMinutes.toInt()} min',
                  onChanged: (value) {
                    setState(() {
                      _breakMinutes = value;
                    });
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveSettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: appGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Salva impostazioni',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeSettingCard extends StatelessWidget {
  final String title;
  final String time;
  final IconData icon;
  final VoidCallback onTap;

  const _TimeSettingCard({
    required this.title,
    required this.time,
    required this.icon,
    required this.onTap,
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
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, color: appGreen, size: 25),
              const SizedBox(width: 15),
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
                time,
                style: const TextStyle(
                  color: appGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.edit_outlined, color: appGrey, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
