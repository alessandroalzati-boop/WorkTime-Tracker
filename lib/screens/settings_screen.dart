
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/notification_settings.dart';
import '../services/background_service.dart';
import '../services/profile_services.dart';
import '../services/theme_service.dart';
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
            final theme = Theme.of(context);

            return AlertDialog(
              title: const Text('Avvisami dopo'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$selectedHours ore',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: selectedHours.toDouble(),
                    min: 1,
                    max: 12,
                    divisions: 11,
                    label: '$selectedHours ore',
                    activeColor: theme.colorScheme.primary,
                    onChanged: (value) {
                      setDialogState(() {
                        selectedHours = value.round();
                      });
                    },
                  ),
                  Text(
                    'Riceverai una notifica se il turno è ancora '
                    'in corso dopo questo tempo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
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

    if (!mounted) return;

    setState(() {
      _notificationHours = result;
    });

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
            final theme = Theme.of(context);

            return AlertDialog(
              title: const Text('Ore giornaliere standard'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$selectedHours ore',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Slider(
                    value: selectedHours.toDouble(),
                    min: 1,
                    max: 12,
                    divisions: 11,
                    label: '$selectedHours ore',
                    activeColor: theme.colorScheme.primary,
                    onChanged: (value) {
                      setDialogState(() {
                        selectedHours = value.round();
                      });
                    },
                  ),
                  Text(
                    'Tutto ciò che supera questo limite verrà '
                    'conteggiato come straordinario.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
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

    if (!mounted) return;

    setState(() {
      _dailyHours = result;
    });

    _showMessage('Ore giornaliere impostate a $result ore');
  }

  Future<void> _changeTheme(ThemeMode mode) async {
    await ThemeService.instance.setTheme(mode);

    if (!mounted) return;

    final message = switch (mode) {
      ThemeMode.light => 'Tema chiaro attivato',
      ThemeMode.dark => 'Tema scuro Midnight Pro attivato',
      ThemeMode.system => 'Tema automatico attivato',
    };

    _showMessage(message);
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

    if (confirm != true || !mounted) return;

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

    if (confirm != true || !mounted) return;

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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const AppHeader(
            title: 'Impostazioni',
            subtitle: 'Personalizza WorkTime',
          ),

          const SizedBox(height: 25),

          // PROFILO
          AnimatedBuilder(
            animation: ProfileService.instance,
            builder: (context, _) {
              final profileImage =
                  ProfileService.instance.profileImage;

              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: colors.surface,
                      backgroundImage: profileImage != null
                          ? MemoryImage(profileImage)
                          : null,
                      child: profileImage == null
                          ? Icon(
                              Icons.person,
                              color: colors.primary,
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
                    foregroundColor: colors.error,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          // ASPETTO
          const SectionTitle(title: 'Aspetto dell’app'),
          const SizedBox(height: 10),

          _ThemeSelector(
            onThemeChanged: _changeTheme,
          ),

          const SizedBox(height: 20),

          // PREFERENZE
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

          // SFONDO PERSONALIZZATO
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colors.outlineVariant,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wallpaper_outlined,
                      color: colors.primary,
                      size: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sfondo personalizzato',
                            style: TextStyle(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Scegli una fotografia dal dispositivo',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                AnimatedBuilder(
                  animation: BackgroundService.instance,
                  builder: (context, _) {
                    final backgroundImage =
                        BackgroundService.instance.imageBytes;

                    if (backgroundImage == null) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                        Text(
                          'Sfondo attualmente selezionato',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    );
                  },
                ),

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
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),

                AnimatedBuilder(
                  animation: BackgroundService.instance,
                  builder: (context, _) {
                    if (BackgroundService.instance.imageBytes == null) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      children: [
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
                              foregroundColor: colors.primary,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          // INFORMAZIONI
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
              _showMessage('Archivio locale');
            },
          ),

          const SizedBox(height: 25),

          Center(
            child: Text(
              'WorkTime v1.0.0',
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// SELETTORE DEL TEMA

class _ThemeSelector extends StatelessWidget {
  final ValueChanged<ThemeMode> onThemeChanged;

  const _ThemeSelector({
    required this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final selectedTheme = ThemeService.instance.themeMode;

        return Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colors.outlineVariant,
              ),
            ),
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  value: ThemeMode.light,
                  groupValue: selectedTheme,
                  activeColor: colors.primary,
                  secondary: Icon(
                    Icons.light_mode_outlined,
                    color: colors.primary,
                  ),
                  title: Text(
                    'Chiaro',
                    style: TextStyle(color: colors.onSurface),
                  ),
                  subtitle: Text(
                    'Nature Light',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      onThemeChanged(value);
                    }
                  },
                ),

                Divider(
                  height: 1,
                  color: colors.outlineVariant,
                ),

                RadioListTile<ThemeMode>(
                  value: ThemeMode.dark,
                  groupValue: selectedTheme,
                  activeColor: colors.primary,
                  secondary: Icon(
                    Icons.dark_mode_outlined,
                    color: colors.primary,
                  ),
                  title: Text(
                    'Scuro',
                    style: TextStyle(color: colors.onSurface),
                  ),
                  subtitle: Text(
                    'Midnight Pro',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      onThemeChanged(value);
                    }
                  },
                ),

                Divider(
                  height: 1,
                  color: colors.outlineVariant,
                ),

                RadioListTile<ThemeMode>(
                  value: ThemeMode.system,
                  groupValue: selectedTheme,
                  activeColor: colors.primary,
                  secondary: Icon(
                    Icons.brightness_auto_outlined,
                    color: colors.primary,
                  ),
                  title: Text(
                    'Automatico',
                    style: TextStyle(color: colors.onSurface),
                  ),
                  subtitle: Text(
                    'Segui le impostazioni del dispositivo',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      onThemeChanged(value);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// WIDGET DELLE IMPOSTAZIONI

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
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colors.outlineVariant,
            ),
          ),
          child: ListTile(
            onTap: onTap,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 17,
              vertical: 5,
            ),
            leading: Icon(
              icon,
              color: colors.primary,
              size: 24,
            ),
            title: Text(
              title,
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            trailing: Icon(
              Icons.chevron_right,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
