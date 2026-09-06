import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:fakt/core/price_watch/price_increase.dart';
import 'package:fakt/core/router/app_router.dart';
import 'notification_planner.dart';
import 'notification_prefs.dart';

/// Notifications locales intelligentes.
///
/// La planification est best-effort et ne bloque jamais un parcours métier.
/// Les digests sont hebdomadaires, en heure locale, et toutes les émissions
/// gérées ici sont repoussées à la fin des heures silencieuses.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _launchRoute;

  static const routeScan = '/scan';
  static const routeAlerts = '/alertes';

  static const _channelId = 'myfakt_alerts';
  static const _channelName = 'Alertes MyFakt';
  static const _channelDesc =
      'Hausses de prix et rappels utiles liés à tes contrats';
  static const _digestChannelId = 'myfakt_digest';
  static const _digestChannelName = 'Digest MyFakt';
  static const _rescanId = 1001;
  static const _reservedDigestIds = 64;

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      final prefs = await NotificationPrefs.instance.load();
      _useTimeZone(prefs.timeZone);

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
      try {
        final launch = await _plugin.getNotificationAppLaunchDetails();
        if (launch?.didNotificationLaunchApp == true) {
          _launchRoute = launch?.notificationResponse?.payload;
        }
      } catch (_) {
        // Non critique.
      }
      _ready = true;
    } catch (_) {
      // Notifications non critiques.
    }
  }

  Future<void> requestPermissions() async {
    if (!_ready) await init();
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    } catch (_) {
      // Jamais bloquant.
    }
  }

  Future<bool?> isEnabled() async {
    if (!_ready) await init();
    try {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        final options = await ios.checkPermissions();
        return options?.isEnabled;
      }
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) return await android.areNotificationsEnabled();
    } catch (_) {
      // État indéterminé.
    }
    return null;
  }

  NotificationDetails get _alertDetails => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  NotificationDetails get _digestDetails => const NotificationDetails(
    android: AndroidNotificationDetails(
      _digestChannelId,
      _digestChannelName,
      channelDescription: 'Un point périodique, sans urgence ni pression',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(presentSound: false),
  );

  /// Affiche une hausse seulement si les deux seuils utilisateur sont atteints.
  /// Pendant les heures silencieuses, l'alerte attend la prochaine heure permise.
  Future<void> showPriceIncrease(
    PriceIncrease increase, {
    String? categoryLabel,
  }) async {
    if (!_ready) await init();
    final prefs = await NotificationPrefs.instance.load();
    if (!prefs.priceIncreaseAlerts ||
        increase.deltaPct.abs() * 100 < prefs.priceThresholdPercent ||
        increase.deltaMonthly.abs() < prefs.priceThresholdEuros) {
      return;
    }

    _useTimeZone(prefs.timeZone);
    final content = priceIncreaseNotif(increase, categoryLabel: categoryLabel);
    final id = increase.category.hashCode & 0x7fffffff;
    try {
      final now = tz.TZDateTime.now(tz.local);
      if (prefs.isQuietAt(_minuteOfDay(now))) {
        await _plugin.zonedSchedule(
          id,
          content.title,
          content.body,
          _outsideQuietHours(now, prefs),
          _alertDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: routeAlerts,
        );
      } else {
        await _plugin.show(
          id,
          content.title,
          content.body,
          _alertDetails,
          payload: routeAlerts,
        );
      }
    } catch (_) {
      // Jamais bloquant.
    }
  }

  /// Reprogramme le rappel contextuel de scan, s'il est autorisé.
  Future<void> scheduleRescanReminder({
    int inDays = kRescanReminderDays,
  }) async {
    if (!_ready) await init();
    final prefs = await NotificationPrefs.instance.load();
    if (!prefs.scanReminder) {
      await cancelRescanReminder();
      return;
    }
    _useTimeZone(prefs.timeZone);
    final content = rescanReminderNotif();
    try {
      await _plugin.cancel(_rescanId);
      final desired = tz.TZDateTime.now(tz.local).add(Duration(days: inDays));
      final when = _outsideQuietHours(desired, prefs);
      await _plugin.zonedSchedule(
        _rescanId,
        content.title,
        content.body,
        when,
        _digestDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: routeScan,
      );
    } catch (_) {
      // Jamais bloquant.
    }
  }

  Future<void> cancelRescanReminder() async {
    try {
      await _plugin.cancel(_rescanId);
    } catch (_) {
      // Jamais bloquant.
    }
  }

  String? consumeLaunchRoute() {
    final route = _launchRoute;
    _launchRoute = null;
    return route;
  }

  static void _onTap(NotificationResponse response) {
    final route = response.payload?.isNotEmpty == true
        ? response.payload!
        : routeScan;
    try {
      appRouter.push(route);
    } catch (_) {
      // Jamais bloquant.
    }
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {
      // Jamais bloquant.
    }
  }

  /// Applique le modèle complet aux notifications locales planifiables.
  /// Le digest est généré côté serveur à partir de données réelles ; on annule
  /// ici les anciens digests génériques locaux pour éviter tout doublon.
  Future<void> applyPreferences(SmartNotificationPreferences prefs) async {
    if (!_ready) await init();
    _useTimeZone(prefs.timeZone);
    await cancelDigest();
    if (!prefs.scanReminder) await cancelRescanReminder();
  }

  Future<void> cancelDigest() async {
    if (!_ready) await init();
    try {
      // Nettoie aussi les anciens rappels quotidiens 2000..2063.
      for (var index = 0; index < _reservedDigestIds; index++) {
        await _plugin.cancel(kDigestBaseId + index);
      }
    } catch (_) {
      // Jamais bloquant.
    }
  }

  /// Planifie au plus un digest par semaine, à l'heure locale choisie.
  Future<void> scheduleWeeklyDigest(
    SmartNotificationPreferences prefs, {
    int horizonWeeks = kDigestHorizonWeeks,
  }) async {
    if (!_ready) await init();
    _useTimeZone(prefs.timeZone);
    try {
      await cancelDigest();
      final now = tz.TZDateTime.now(tz.local);
      final hour = prefs.localNotificationMinutes ~/ 60;
      final minute = prefs.localNotificationMinutes % 60;
      var first = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (!first.isAfter(now)) {
        first = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + 1,
          hour,
          minute,
        );
      }
      first = _outsideQuietHours(first, prefs);

      for (var index = 0; index < horizonWeeks; index++) {
        final when = tz.TZDateTime(
          tz.local,
          first.year,
          first.month,
          first.day + index * 7,
          first.hour,
          first.minute,
        );
        final content = weeklyDigestNotif(index);
        await _plugin.zonedSchedule(
          kDigestBaseId + index,
          content.title,
          content.body,
          when,
          _digestDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: routeAlerts,
        );
      }
    } catch (_) {
      // Jamais bloquant.
    }
  }

  // API historique conservée : elle programme désormais un digest hebdomadaire
  // en heure locale au lieu de 14 notifications quotidiennes en UTC.
  Future<void> applyDailyEngagement({
    required bool enabled,
    int hourUtc = kDailyEngagementHourUtc,
  }) async {
    final current = await NotificationPrefs.instance.load();
    final localHour = (hourUtc + DateTime.now().timeZoneOffset.inHours) % 24;
    await applyPreferences(
      current.copyWith(
        digest: enabled,
        localNotificationMinutes: localHour * 60,
      ),
    );
  }

  Future<void> cancelDailyEngagement({
    int horizonDays = kDailyEngagementHorizonDays,
  }) => cancelDigest();

  Future<void> scheduleDailyEngagement({
    int horizonDays = kDailyEngagementHorizonDays,
    int hourUtc = kDailyEngagementHourUtc,
  }) => applyDailyEngagement(enabled: true, hourUtc: hourUtc);

  void _useTimeZone(String identifier) {
    try {
      tz.setLocalLocation(tz.getLocation(identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
  }

  static int _minuteOfDay(tz.TZDateTime value) =>
      value.hour * 60 + value.minute;

  static tz.TZDateTime _outsideQuietHours(
    tz.TZDateTime desired,
    SmartNotificationPreferences prefs,
  ) {
    if (!prefs.isQuietAt(_minuteOfDay(desired))) return desired;
    final endHour = prefs.quietEndMinutes ~/ 60;
    final endMinute = prefs.quietEndMinutes % 60;
    final crossesMidnight = prefs.quietStartMinutes > prefs.quietEndMinutes;
    final moveToTomorrow =
        crossesMidnight && _minuteOfDay(desired) >= prefs.quietStartMinutes;
    return tz.TZDateTime(
      tz.local,
      desired.year,
      desired.month,
      desired.day + (moveToTomorrow ? 1 : 0),
      endHour,
      endMinute,
    );
  }
}
