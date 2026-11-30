import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'notification_settings.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const int _notificationTimerAttivo = 900;

  static bool _initialized = false;

  // ============================================================
  // INIZIALIZZAZIONE
  // ============================================================
  static Future<void> inizializza() async {
    if (kIsWeb || _initialized) return;

    tzdata.initializeTimeZones();

    final offset = DateTime.now().timeZoneOffset;
    final hours = offset.inHours;
    final timezoneName =
        hours >= 0 ? 'Etc/GMT-${hours}' : 'Etc/GMT+${-hours}';

    try {
      tz.setLocalLocation(tz.getLocation(timezoneName));
      debugPrint('🌍 Timezone: $timezoneName');
    } catch (e) {
      debugPrint('⚠️ Timezone fallback Europe/Rome ($e)');
      tz.setLocalLocation(tz.getLocation('Europe/Rome'));
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(settings: settings);

    const channel = AndroidNotificationChannel(
      'worktime_channel',
      'Notifiche WorkTime',
      description: 'Promemoria del turno lavorativo',
      importance: Importance.max,
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(channel);
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  // ============================================================
  // PROGRAMMA L'AVVISO "TIMER ANCORA ATTIVO"
  // Legge le ore dalle preferenze (default 9).
  // ============================================================
  static Future<void> programmaAvvisoTimerAttivo({
    required DateTime inizioTurno,
    Duration? durataAvviso,
  }) async {
    if (kIsWeb) return;

    await inizializza();
    await annullaAvvisoTimerAttivo();

    // Se non passata esplicitamente, leggi dalle preferenze.
    final durata = durataAvviso ??
        Duration(hours: await NotificationSettings.getHours());

    final adesso = tz.TZDateTime.now(tz.local);
    final dataNotifica =
        tz.TZDateTime.from(inizioTurno.add(durata), tz.local);

    if (!dataNotifica.isAfter(adesso)) {
      debugPrint('⏭️ Avviso SALTATO: $dataNotifica <= $adesso');
      return;
    }

    debugPrint('✅ Avviso programmato per $dataNotifica (ora: $adesso)');

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'worktime_channel',
        'Notifiche WorkTime',
        channelDescription: 'Promemoria del turno lavorativo',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    await _notifications.zonedSchedule(
      id: _notificationTimerAttivo,
      title: 'WorkTime',
      body:
          'Hey, il timer è ancora in esecuzione. Hai dimenticato di terminare il turno?',
      scheduledDate: dataNotifica,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  // ============================================================
  // ANNULLA L'AVVISO
  // ============================================================
  static Future<void> annullaAvvisoTimerAttivo() async {
    await _notifications.cancel(id: _notificationTimerAttivo);
    debugPrint('🗑️ Avviso timer annullato');
  }

  // ============================================================
  // ALIAS PER COMPATIBILITÀ CON home_screen.dart
  // ============================================================
  static Future<void> programmaControlliTurno({
    required DateTime inizioTurno,
    Duration? durataAvviso,
  }) =>
      programmaAvvisoTimerAttivo(
        inizioTurno: inizioTurno,
        durataAvviso: durataAvviso,
      );

  static Future<void> annullaControlliTurno() =>
      annullaAvvisoTimerAttivo();

  // ============================================================
  // NOTIFICA IMMEDIATA
  // ============================================================
  static Future<void> mostraNotifica({
    required String titolo,
    required String messaggio,
  }) async {
    if (kIsWeb) return;
    await inizializza();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'worktime_channel',
        'Notifiche WorkTime',
        channelDescription: 'Promemoria del turno lavorativo',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    await _notifications.show(
      id: 1000,
      title: titolo,
      body: messaggio,
      notificationDetails: details,
    );
  }
}