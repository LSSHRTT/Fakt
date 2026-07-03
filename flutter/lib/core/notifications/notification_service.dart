import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../price_watch/price_increase.dart';
import '../router/app_router.dart';
import 'notification_planner.dart';

/// Notifications locales (hausses de prix + rappel de surveillance passive).
/// I/O uniquement : le contenu et les décisions sont PURS (notification_planner,
/// testé). Jamais bloquant : toute erreur est avalée (les notifs sont un bonus).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Route à ouvrir si l'app a été lancée par un tap de notification (cold
  /// start). Consommée une fois par `consumeLaunchRoute`.
  String? _launchRoute;

  /// Payloads de navigation (deep-link) selon le type de notification.
  static const routeScan = '/scan';
  static const routeAlerts = '/alertes';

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
        onDidReceiveNotificationResponse: _onTap,
      );
      // Démarrage à froid via un tap de notification : on mémorise la route
      // pour naviguer une fois l'app prête (voir consumeLaunchRoute).
      try {
        final launch = await _plugin.getNotificationAppLaunchDetails();
        if (launch?.didNotificationLaunchApp == true) {
          _launchRoute = launch?.notificationResponse?.payload;
        }
      } catch (_) {/* non critique */}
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

  /// Les notifications sont-elles autorisées au niveau de l'OS ?
  /// - true/false selon l'état système ;
  /// - null si indéterminé (plateforme non gérée, hors appareil) → on ne relance
  ///   PAS vers les Réglages dans ce cas (évite une fausse relance).
  Future<bool?> isEnabled() async {
    if (!_ready) await init();
    try {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final opts = await ios.checkPermissions();
        return opts?.isEnabled;
      }
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.areNotificationsEnabled();
      }
    } catch (_) {/* indéterminé */}
    return null;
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
      await _plugin.show(inc.category.hashCode & 0x7fffffff, c.title, c.body, _details,
          payload: routeAlerts);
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
        payload: routeScan,
      );
    } catch (_) {/* jamais bloquant */}
  }

  /// Récupère (une seule fois) la route d'un lancement à froid par notification.
  /// À appeler quand l'app est prête ; renvoie null s'il n'y en a pas.
  String? consumeLaunchRoute() {
    final r = _launchRoute;
    _launchRoute = null;
    return r;
  }

  /// Tap sur une notification (app au 1er plan / en arrière-plan) : deep-link
  /// vers la route portée par le payload (défaut : écran de scan).
  static void _onTap(NotificationResponse response) {
    final route = (response.payload?.isNotEmpty == true) ? response.payload! : routeScan;
    try {
      appRouter.push(route);
    } catch (_) {/* jamais bloquant */}
  }

  /// Annule toutes les notifications (ex. à la déconnexion).
  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {/* jamais bloquant */}
  }

  /// Applique la préférence utilisateur : programme les rappels quotidiens si
  /// [enabled], sinon les annule. Point d'entrée unique appelé au démarrage et
  /// depuis les Réglages.
  Future<void> applyDailyEngagement({
    required bool enabled,
    int hourUtc = kDailyEngagementHourUtc,
  }) async {
    if (enabled) {
      await scheduleDailyEngagement(hourUtc: hourUtc);
    } else {
      await cancelDailyEngagement();
    }
  }

  /// Annule tous les rappels quotidiens planifiés (plage d'IDs réservée).
  Future<void> cancelDailyEngagement({
    int horizonDays = kDailyEngagementHorizonDays,
  }) async {
    if (!_ready) await init();
    try {
      for (var i = 0; i < horizonDays; i++) {
        await _plugin.cancel(kDailyEngagementBaseId + i);
      }
    } catch (_) {/* jamais bloquant */}
  }

  /// (Re)programme les rappels QUOTIDIENS d'engagement sur une fenêtre glissante
  /// de [horizonDays] jours, à [hourUtc]. Notifications LOCALES → fonctionne
  /// app fermée et pour les comptes GRATUITS (aucun serveur/push).
  ///
  /// À appeler à chaque ouverture de l'app : on ré-remplit la fenêtre pour que
  /// les rappels ne s'épuisent jamais (chaque ouverture repousse l'horizon).
  Future<void> scheduleDailyEngagement({
    int horizonDays = kDailyEngagementHorizonDays,
    int hourUtc = kDailyEngagementHourUtc,
  }) async {
    if (!_ready) await init();
    try {
      final now = tz.TZDateTime.now(tz.local);

      // Première échéance : aujourd'hui à [hourUtc] si encore à venir, sinon demain.
      var first = tz.TZDateTime(tz.local, now.year, now.month, now.day, hourUtc);
      if (!first.isAfter(now)) first = first.add(const Duration(days: 1));

      for (var i = 0; i < horizonDays; i++) {
        final id = kDailyEngagementBaseId + i;
        await _plugin.cancel(id); // évite les doublons d'une planif précédente
        final when = first.add(Duration(days: i));
        final c = dailyEngagementNotif(i);
        await _plugin.zonedSchedule(
          id,
          c.title,
          c.body,
          when,
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: routeScan,
        );
      }
    } catch (_) {/* jamais bloquant */}
  }
}
