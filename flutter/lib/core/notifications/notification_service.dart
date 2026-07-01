import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../price_watch/price_increase.dart';
import 'notification_planner.dart';

/// Notifications locales (hausses de prix + rappel de surveillance passive).
/// I/O uniquement : le contenu et les décisions sont PURS (notification_planner,
/// testé). Jamais bloquant : toute erreur est avalée (les notifs sont un bonus).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelId = 'myfakt_alerts';
  static const _channelName = 'Alertes MyFakt';
  static const _channelDesc = 'Hausses de prix et rappels de surveillance de tes contrats';
  static const _rescanId = 1001;

  /// Initialise le plugin + le fuseau horaire. N'affiche PAS de demande de
  /// permission (contextuelle : voir `requestPermissions`, appelée au 1er scan).
  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      // Rappel à ~30 jours + planification INEXACTE : la précision du fuseau
      // est sans enjeu -> on évite un plugin natif de fuseau en fixant UTC.
      tz.setLocalLocation(tz.getLocation('UTC'));
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(android: android, iOS: darwin),
      );
      _ready = true;
    } catch (_) {/* notifications non critiques */}
  }

  /// Demande la permission (contextuel : après le 1er scan réussi). No-op si
  /// déjà accordée.
  Future<void> requestPermissions() async {
    if (!_ready) await init();
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {/* jamais bloquant */}
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

  /// Notifie immédiatement une hausse de prix détectée.
  Future<void> showPriceIncrease(PriceIncrease inc, {String? categoryLabel}) async {
    if (!_ready) await init();
    final c = priceIncreaseNotif(inc, categoryLabel: categoryLabel);
    try {
      await _plugin.show(inc.category.hashCode & 0x7fffffff, c.title, c.body, _details);
    } catch (_) {/* jamais bloquant */}
  }

  /// (Re)programme le rappel « re-scanne tes contrats » à +[inDays] jours.
  /// Surveillance passive : fonctionne même app fermée. Planification INEXACTE
  /// (pas besoin de la permission Android « alarmes exactes »).
  Future<void> scheduleRescanReminder({int inDays = kRescanReminderDays}) async {
    if (!_ready) await init();
    final c = rescanReminderNotif();
    try {
      await _plugin.cancel(_rescanId);
      final when = tz.TZDateTime.now(tz.local).add(Duration(days: inDays));
      await _plugin.zonedSchedule(
        _rescanId,
        c.title,
        c.body,
        when,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {/* jamais bloquant */}
  }

  /// Annule toutes les notifications (ex. à la déconnexion).
  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {/* jamais bloquant */}
  }
}
