import 'package:shared_preferences/shared_preferences.dart';

import 'package:fakt/core/config/supabase_client.dart';
import 'notification_planner.dart';
import 'push_token_service.dart';

/// Modèle complet des choix de notifications intelligentes.
///
/// Les heures sont stockées en minutes depuis minuit dans le fuseau [timeZone],
/// jamais en UTC. Cela évite les décalages visibles lors des changements
/// heure d'été / heure d'hiver.
class SmartNotificationPreferences {
  const SmartNotificationPreferences({
    this.priceIncreaseAlerts = true,
    this.savingsAlerts = true,
    this.digest = true,
    this.scanReminder = true,
    this.dueDateAlerts = true,
    this.letterTracking = true,
    this.quotaAlerts = true,
    this.priceThresholdPercent = 5,
    this.priceThresholdEuros = 2,
    this.quietHours = true,
    this.quietStartMinutes = 22 * 60,
    this.quietEndMinutes = 8 * 60,
    this.localNotificationMinutes = kDigestDefaultLocalMinutes,
    this.timeZone = 'UTC',
  });

  final bool priceIncreaseAlerts;
  final bool savingsAlerts;
  final bool digest;
  final bool scanReminder;
  final bool dueDateAlerts;
  final bool letterTracking;
  final bool quotaAlerts;
  final double priceThresholdPercent;
  final double priceThresholdEuros;
  final bool quietHours;
  final int quietStartMinutes;
  final int quietEndMinutes;
  final int localNotificationMinutes;
  final String timeZone;

  SmartNotificationPreferences copyWith({
    bool? priceIncreaseAlerts,
    bool? savingsAlerts,
    bool? digest,
    bool? scanReminder,
    bool? dueDateAlerts,
    bool? letterTracking,
    bool? quotaAlerts,
    double? priceThresholdPercent,
    double? priceThresholdEuros,
    bool? quietHours,
    int? quietStartMinutes,
    int? quietEndMinutes,
    int? localNotificationMinutes,
    String? timeZone,
  }) {
    return SmartNotificationPreferences(
      priceIncreaseAlerts: priceIncreaseAlerts ?? this.priceIncreaseAlerts,
      savingsAlerts: savingsAlerts ?? this.savingsAlerts,
      digest: digest ?? this.digest,
      scanReminder: scanReminder ?? this.scanReminder,
      dueDateAlerts: dueDateAlerts ?? this.dueDateAlerts,
      letterTracking: letterTracking ?? this.letterTracking,
      quotaAlerts: quotaAlerts ?? this.quotaAlerts,
      priceThresholdPercent:
          priceThresholdPercent ?? this.priceThresholdPercent,
      priceThresholdEuros: priceThresholdEuros ?? this.priceThresholdEuros,
      quietHours: quietHours ?? this.quietHours,
      quietStartMinutes: quietStartMinutes ?? this.quietStartMinutes,
      quietEndMinutes: quietEndMinutes ?? this.quietEndMinutes,
      localNotificationMinutes:
          localNotificationMinutes ?? this.localNotificationMinutes,
      timeZone: timeZone ?? this.timeZone,
    );
  }

  bool isQuietAt(int minuteOfDay) {
    if (!quietHours || quietStartMinutes == quietEndMinutes) return false;
    if (quietStartMinutes < quietEndMinutes) {
      return minuteOfDay >= quietStartMinutes && minuteOfDay < quietEndMinutes;
    }
    return minuteOfDay >= quietStartMinutes || minuteOfDay < quietEndMinutes;
  }

  Map<String, Object?> toRemoteJson(String userId) {
    final enabledTypes = <String>[
      if (priceIncreaseAlerts) 'price_increase',
      if (savingsAlerts) 'savings_opportunity',
      if (dueDateAlerts) 'contract_deadline',
      if (scanReminder) 'bill_expected',
      if (digest) 'monthly_digest',
      if (letterTracking) 'letter_followup',
      // `quota_reset` reste exclu tant qu'aucune date serveur fiable n'existe.
    ];
    return {
      'user_id': userId,
      'enabled_types': enabledTypes,
      'digest_frequency': digest ? 'weekly' : 'off',
      'scan_reminders_enabled': scanReminder,
      'deadline_reminders_enabled': dueDateAlerts,
      'price_threshold_percent': priceThresholdPercent,
      'price_threshold_amount': priceThresholdEuros,
      'quiet_hours_start': quietHours
          ? _minutesAsSqlTime(quietStartMinutes)
          : null,
      'quiet_hours_end': quietHours ? _minutesAsSqlTime(quietEndMinutes) : null,
      'timezone': timeZone,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  static String _minutesAsSqlTime(int minutes) {
    final hour = (minutes ~/ 60).toString().padLeft(2, '0');
    final minute = (minutes % 60).toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }
}

/// Persistance locale, migration et synchronisation best-effort.
///
/// Le local reste la source de vérité : une table absente, une RLS restrictive
/// ou une connexion indisponible ne doit jamais empêcher les réglages de
/// fonctionner. Les anciennes méthodes sont conservées pour une migration
/// douce des appelants existants.
class NotificationPrefs {
  NotificationPrefs._();
  static final NotificationPrefs instance = NotificationPrefs._();

  static const _schemaVersion = 2;
  static const _kSchemaVersion = 'notif_preferences_schema_version';
  static const _kSyncPending = 'notif_preferences_sync_pending';

  // Anciennes clés, conservées en lecture et en écriture pendant la migration.
  static const _kDailyEnabled = 'notif_daily_enabled';
  static const _kDailyHourUtc = 'notif_daily_hour_utc';
  static const _kAlertsEnabled = 'notif_alerts_enabled';

  static const _kPriceIncrease = 'notif_price_increase_enabled';
  static const _kSavings = 'notif_savings_enabled';
  static const _kDigest = 'notif_digest_enabled';
  static const _kScanReminder = 'notif_scan_reminder_enabled';
  static const _kDueDates = 'notif_due_dates_enabled';
  static const _kLetterTracking = 'notif_letter_tracking_enabled';
  static const _kQuota = 'notif_quota_enabled';
  static const _kThresholdPercent = 'notif_price_threshold_percent';
  static const _kThresholdEuros = 'notif_price_threshold_euros';
  static const _kQuietHours = 'notif_quiet_hours_enabled';
  static const _kQuietStart = 'notif_quiet_start_minutes';
  static const _kQuietEnd = 'notif_quiet_end_minutes';
  static const _kLocalTime = 'notif_local_time_minutes';
  static const _kTimeZone = 'notif_timezone';

  Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  Future<SmartNotificationPreferences> load() async {
    final p = await _p;
    final nativeZone = await PushTokenService.instance
        .localTimeZoneIdentifier();
    final zone = nativeZone ?? p.getString(_kTimeZone) ?? 'UTC';

    final hasNewDigestKey = p.containsKey(_kDigest);
    final oldDailyHour = p.getInt(_kDailyHourUtc);
    final migratedLocalMinutes = oldDailyHour == null
        ? kDigestDefaultLocalMinutes
        : _utcHourToLocalMinutes(oldDailyHour);

    final value = SmartNotificationPreferences(
      priceIncreaseAlerts:
          p.getBool(_kPriceIncrease) ?? p.getBool(_kAlertsEnabled) ?? true,
      savingsAlerts: p.getBool(_kSavings) ?? true,
      digest: p.getBool(_kDigest) ?? p.getBool(_kDailyEnabled) ?? true,
      scanReminder: p.getBool(_kScanReminder) ?? true,
      dueDateAlerts: p.getBool(_kDueDates) ?? true,
      letterTracking: p.getBool(_kLetterTracking) ?? true,
      quotaAlerts: p.getBool(_kQuota) ?? true,
      priceThresholdPercent: p.getDouble(_kThresholdPercent) ?? 5,
      priceThresholdEuros: p.getDouble(_kThresholdEuros) ?? 2,
      quietHours: p.getBool(_kQuietHours) ?? true,
      quietStartMinutes: _validMinutes(p.getInt(_kQuietStart), 22 * 60),
      quietEndMinutes: _validMinutes(p.getInt(_kQuietEnd), 8 * 60),
      localNotificationMinutes: _validMinutes(
        p.getInt(_kLocalTime),
        migratedLocalMinutes,
      ),
      timeZone: zone,
    );

    if (p.getInt(_kSchemaVersion) != _schemaVersion ||
        !hasNewDigestKey ||
        p.getString(_kTimeZone) != zone) {
      await _writeLocal(p, value);
    }
    return value;
  }

  /// Met à jour le fuseau de l'appareil puis tente une synchronisation distante.
  Future<SmartNotificationPreferences> refreshContextAndSync() async {
    final value = await load();
    await syncBestEffort(value);
    return value;
  }

  Future<void> save(SmartNotificationPreferences value) async {
    final p = await _p;
    await _writeLocal(p, value);
    await p.setBool(_kSyncPending, true);
    await syncBestEffort(value);
  }

  Future<void> _writeLocal(
    SharedPreferences p,
    SmartNotificationPreferences value,
  ) async {
    await Future.wait([
      p.setInt(_kSchemaVersion, _schemaVersion),
      p.setBool(_kPriceIncrease, value.priceIncreaseAlerts),
      p.setBool(_kSavings, value.savingsAlerts),
      p.setBool(_kDigest, value.digest),
      p.setBool(_kScanReminder, value.scanReminder),
      p.setBool(_kDueDates, value.dueDateAlerts),
      p.setBool(_kLetterTracking, value.letterTracking),
      p.setBool(_kQuota, value.quotaAlerts),
      p.setDouble(_kThresholdPercent, value.priceThresholdPercent),
      p.setDouble(_kThresholdEuros, value.priceThresholdEuros),
      p.setBool(_kQuietHours, value.quietHours),
      p.setInt(_kQuietStart, value.quietStartMinutes),
      p.setInt(_kQuietEnd, value.quietEndMinutes),
      p.setInt(_kLocalTime, value.localNotificationMinutes),
      p.setString(_kTimeZone, value.timeZone),
      // Alias historiques : aucun downgrade ne perd les trois choix existants.
      p.setBool(_kDailyEnabled, value.digest),
      p.setInt(
        _kDailyHourUtc,
        _localMinutesToUtcHour(value.localNotificationMinutes),
      ),
      p.setBool(_kAlertsEnabled, value.priceIncreaseAlerts),
    ]);
  }

  /// Synchronisation vers `notification_preferences`, volontairement tolérante.
  Future<void> syncBestEffort(SmartNotificationPreferences value) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      await supabase
          .from('notification_preferences')
          .upsert(value.toRemoteJson(userId), onConflict: 'user_id');
      final p = await _p;
      await p.setBool(_kSyncPending, false);
    } catch (_) {
      // Le réglage local reste utilisable hors-ligne, avant l'initialisation
      // Supabase ou avant le déploiement de la table/RLS.
    }
  }

  // Compatibilité source avec les trois méthodes historiques.
  Future<bool> dailyEnabled() async => (await load()).digest;
  Future<int> dailyHourUtc() async =>
      _localMinutesToUtcHour((await load()).localNotificationMinutes);
  Future<bool> alertsEnabled() async => (await load()).priceIncreaseAlerts;

  Future<void> setDailyEnabled(bool value) async {
    final current = await load();
    await save(current.copyWith(digest: value));
  }

  Future<void> setDailyHourUtc(int hour) async {
    final current = await load();
    await save(
      current.copyWith(
        localNotificationMinutes: _utcHourToLocalMinutes(hour.clamp(0, 23)),
      ),
    );
  }

  Future<void> setAlertsEnabled(bool value) async {
    final current = await load();
    await save(current.copyWith(priceIncreaseAlerts: value));
  }

  static int _validMinutes(int? value, int fallback) {
    if (value == null || value < 0 || value >= 24 * 60) return fallback;
    return value;
  }

  static int _utcHourToLocalMinutes(int utcHour) {
    final offset = DateTime.now().timeZoneOffset.inMinutes;
    return ((utcHour * 60 + offset) % (24 * 60) + (24 * 60)) % (24 * 60);
  }

  static int _localMinutesToUtcHour(int localMinutes) {
    final offset = DateTime.now().timeZoneOffset.inMinutes;
    final utcMinutes =
        ((localMinutes - offset) % (24 * 60) + (24 * 60)) % (24 * 60);
    return utcMinutes ~/ 60;
  }
}
