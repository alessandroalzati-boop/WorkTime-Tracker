
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/notification_settings.dart';
import '../services/background_service.dart';
import '../services/profile_services.dart';
import '../widgets/app_widgets.dart';
import 'schedule_screen.dart';
import 'support_center_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ImagePicker _picker = ImagePicker();

  bool _isPickingBackground = false;
  bool _isPickingProfile = false;

  int _notificationHours = 9;
  bool _isLoadingHours = true;

  int _dailyHours = 8;
  bool _isLoadingDailyHours = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationHours();
    _loadDailyHours();
  }

  Future<void> _loadNotificationHours() async {
    final hours = await NotificationSettings.getHours();
    if (!mounted) return;

    setState(() {
      _notificationHours = hours;
      _isLoadingHours = false;
    });
  }

  Future<void> _showNotificationHoursDialog() async {
    int selectedHours = _notificationHours;

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Avvisami dopo'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$selectedHours ore',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: appGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: selectedHours.toDouble(),
                    min: 1,
                    max: 12,
                    divisions: 11,
                    label: '$selectedHours ore',
                    activeColor: appGreen,
                    onChanged: (value) {
                      setDialogState(() {
                        selectedHours = value.round();
                      });
                    },
                  ),
                  const Text(
                    'Riceverai una notifica se il turno è ancora '
                    'in corso dopo questo tempo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: appGrey),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Annulla'),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, selectedHours),
                  child: const Text('Salva'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;

    await NotificationSettings.setHours(result);

    setState(() {
      _notificationHours = result;
    });

    if (!mounted) return;
    _showMessage('Avviso impostato a $result ore');
  }

  Future<void> _loadDailyHours() async {
    final hours = await NotificationSettings.getDailyHours();
    if (!mounted) return;

    setState(() {
      _dailyHours = hours;
      _isLoadingDailyHours = false;
    });
  }

  Future<void> _showDailyHoursDialog() async {
    int selectedHours = _dailyHours;

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Ore giornaliere standard'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$selectedHours ore',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: appGreen,
                    ),
                  ),
                  Slider(
                    value: selectedHours.toDouble(),
                    min: 1,
                    max: 12,
                    divisions: 11,
                    label: '$selectedHours ore',
                    activeColor: appGreen,
                    onChanged: (value) {
                      setDialogState(() {
                        selectedHours = value.round();
                      });
                    },
                  ),
                  const Text(
                    'Tutto ciò che supera questo limite verrà '
                    'conteggiato come straordinario.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: appGrey),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Annulla'),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, selectedHours),
                  child: const Text('Salva'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;

    await NotificationSettings.setDailyHours(result);

    setState(() {
      _dailyHours = result;
    });

    _showMessage('Ore giornaliere impostate a $result ore');
  }

  Future<void> _selectBackground() async {
    if (_isPickingBackground) return;

    setState(() {
      _isPickingBackground = true;
    });

    try {
      final pickedImage = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (pickedImage == null) return;

      final imageBytes = await pickedImage.readAsBytes();

      if (imageBytes.isEmpty) {
        throw Exception('Immagine non valida.');
      }

      await BackgroundService.instance.setBackground(imageBytes);

      if (!mounted) return;

      _showMessage('Sfondo personalizzato salvato!');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Errore durante la selezione: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isPickingBackground = false;
        });
      }
    }
  }

  Future<void> _removeBackground() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ripristinare lo sfondo?'),
          content: const Text(
            'La fotografia personalizzata verrà rimossa '
            'e tornerà lo sfondo originale di WorkTime.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ripristina'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await BackgroundService.instance.removeBackground();

      if (!mounted) return;

      _showMessage('Sfondo originale ripristinato!');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Errore durante il ripristino: $error');
    }
  }

  Future<void> _selectProfileImage() async {
    if (_isPickingProfile) return;

    setState(() {
      _isPickingProfile = true;
    });

    try {
      final pickedImage = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
      );

      if (pickedImage == null) return;

      final imageBytes = await pickedImage.readAsBytes();

      if (imageBytes.isEmpty) {
        throw Exception('Immagine non valida.');
      }

      await ProfileService.instance.setProfileImage(imageBytes);

      if (!mounted) return;

      _showMessage('Foto profilo aggiornata!');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Errore durante il caricamento: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isPickingProfile = false;
        });
      }
    }
  }

  Future<void> _removeProfileImage() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Rimuovere la foto profilo?'),
          content: const Text(
            'La fotografia verrà eliminata '
            'e tornerà l’icona del profilo originale.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Rimuovi'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await ProfileService.instance.removeProfileImage();

      if (!mounted) return;

      _showMessage('Foto profilo rimossa!');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Errore durante la rimozione: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backgroundImage = BackgroundService.instance.imageBytes;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const AppHeader(
            title: 'Impostazioni',
            subtitle: 'Personalizza WorkTime',
          ),

          const SizedBox(height: 25),

          AnimatedBuilder(
            animation: ProfileService.instance,
            builder: (context, _) {
              final profileImage =
                  ProfileService.instance.profileImage;

              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: appGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      backgroundImage: profileImage != null
                          ? MemoryImage(profileImage)
                          : null,
                      child: profileImage == null
                          ? const Icon(
                              Icons.person,
                              color: appGreen,
                              size: 34,
                            )
                          : null,
                    ),
                    const SizedBox(width: 15),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Il mio profilo',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Gestione personale',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _isPickingProfile
                          ? null
                          : _selectProfileImage,
                      tooltip: 'Modifica foto profilo',
                      icon: _isPickingProfile
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.camera_alt_outlined,
                              color: Colors.white,
                            ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 10),

          AnimatedBuilder(
            animation: ProfileService.instance,
            builder: (context, _) {
              final profileImage =
                  ProfileService.instance.profileImage;

              if (profileImage == null) {
                return const SizedBox.shrink();
              }

              return Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed:
                      _isPickingProfile ? null : _removeProfileImage,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Rimuovi foto profilo'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          const SectionTitle(title: 'Preferenze'),
          const SizedBox(height: 10),

          _SettingsTile(
            icon: Icons.schedule,
            title: 'Orario di lavoro',
            subtitle: 'Entrata, uscita e pausa',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ScheduleScreen(),
                ),
              );
            },
          ),

          _SettingsTile(
            icon: Icons.notifications_outlined,
            title: 'Notifiche',
            subtitle: _isLoadingHours
                ? 'Caricamento...'
                : 'Avvisami se il turno è ancora attivo dopo '
                    '$_notificationHours ore',
            onTap: _isLoadingHours
                ? null
                : _showNotificationHoursDialog,
          ),

          _SettingsTile(
            icon: Icons.more_time,
            title: 'Ore giornaliere',
            subtitle: _isLoadingDailyHours
                ? 'Caricamento...'
                : 'Straordinari oltre $_dailyHours ore',
            onTap:
                _isLoadingDailyHours ? null : _showDailyHoursDialog,
          ),

          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.wallpaper_outlined,
                      color: appGreen,
                      size: 25,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sfondo personalizzato',
                            style: TextStyle(
                              color: appText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Scegli una fotografia dal dispositivo',
                            style: TextStyle(
                              color: appGrey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                if (backgroundImage != null) ...[
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(
                      backgroundImage,
                      width: double.infinity,
                      height: 150,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sfondo attualmente selezionato',
                    style: TextStyle(color: appGrey, fontSize: 12),
                  ),
                ],

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isPickingBackground
                        ? null
                        : _selectBackground,
                    icon: _isPickingBackground
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.photo_library_outlined),
                    label: Text(
                      _isPickingBackground
                          ? 'Caricamento...'
                          : 'Seleziona immagine',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: appGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),

                if (backgroundImage != null) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isPickingBackground
                          ? null
                          : _removeBackground,
                      icon: const Icon(Icons.restore),
                      label: const Text(
                        'Ripristina sfondo originale',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: appGreen,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 25),

          const SectionTitle(title: 'Informazioni'),
          const SizedBox(height: 10),

          _SettingsTile(
            icon: Icons.info_outline,
            title: 'Informazioni sull’app',
            subtitle: 'Versione e dettagli',
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'WorkTime',
                applicationVersion: '1.0.1',
                applicationLegalese:
                    'Gestione delle ore lavorative',
              );
            },
          ),

          // NUOVO CENTRO ASSISTENZA
          _SettingsTile(
            icon: Icons.support_agent,
            title: 'Centro Assistenza',
            subtitle: 'Chat, domande frequenti e contatti',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SupportCenterScreen(),
                ),
              );
            },
          ),

          _SettingsTile(
            icon: Icons.storage_outlined,
            title: 'Dati e archivio',
            subtitle: 'Gestione delle registrazioni',
            onTap: () {
              _showMessage(
                'Archivio locale',
              );
            },
          ),

          const SizedBox(height: 25),

          const Center(
            child: Text(
              'WorkTime v1.0.0',
              style: TextStyle(color: appGrey, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 17, vertical: 5),
          leading: Icon(icon, color: appGreen, size: 24),
          title: Text(
            title,
            style: const TextStyle(
              color: appText,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: appGrey, fontSize: 12),
          ),
          trailing: const Icon(
            Icons.chevron_right,
            color: appGrey,
          ),
        ),
      ),
    );
  }
}
