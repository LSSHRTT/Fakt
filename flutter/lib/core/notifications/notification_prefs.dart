import 'package:shared_preferences/shared_preferences.dart';

import 'notification_planner.dart';

/// Préférences de notifications contrôlées par l'utilisateur (persistées via
/// shared_preferences). I/O seulement ; valeurs par défaut « activées » pour
/// préserver la rétention, mais l'utilisateur peut tout couper depuis Réglages.
class NotificationPrefs {
  NotificationPrefs._();
  static final NotificationPrefs instance = NotificationPrefs._();

  static const _kDailyEnabled = 'notif_daily_enabled';
  static const _kDailyHourUtc = 'notif_daily_hour_utc';
  static const _kAlertsEnabled = 'notif_alerts_enabled';

  Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  /// Rappels quotidiens d'engagement activés ? (défaut : oui)
  Future<bool> dailyEnabled() async => (await _p).getBool(_kDailyEnabled) ?? true;

  /// Heure (UTC) du rappel quotidien (défaut : `kDailyEngagementHourUtc`).
  Future<int> dailyHourUtc() async =>
      (await _p).getInt(_kDailyHourUtc) ?? kDailyEngagementHourUtc;

  /// Alertes de hausse de prix activées ? (défaut : oui)
  Future<bool> alertsEnabled() async => (await _p).getBool(_kAlertsEnabled) ?? true;

  Future<void> setDailyEnabled(bool v) async => (await _p).setBool(_kDailyEnabled, v);

  Future<void> setDailyHourUtc(int hour) async =>
      (await _p).setInt(_kDailyHourUtc, hour.clamp(0, 23));

  Future<void> setAlertsEnabled(bool v) async => (await _p).setBool(_kAlertsEnabled, v);
}
