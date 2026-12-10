import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:push/push.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'notification_links.dart';

/// Réglages de notifications de l'utilisateur (table notification_preferences).
class NotificationPrefs {
  const NotificationPrefs({required this.reminders, required this.marketing});

  /// Alertes utiles : rappels de scan, échéances.
  final bool reminders;

  /// Accord explicite pour les conseils et offres Premium (désactivé par défaut).
  final bool marketing;
}

/// Notifications iPhone (APNs direct, sans Firebase) : permission, inscription
/// de l'appareil auprès du serveur, notifications touchées, réglages.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  SupabaseClient get _db => Supabase.instance.client;

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Faux sur Android tant que FCM n'est pas branché : les écrans masquent
  /// alors les réglages de notifications.
  bool get supported => _supported;

  final _taps = StreamController<NotificationTarget>.broadcast();

  /// Notifications touchées (y compris celle qui a ouvert l'app).
  Stream<NotificationTarget> get taps => _taps.stream;

  final List<VoidCallback> _subscriptions = [];
  String? _token;

  /// À appeler une fois connecté, après s'être abonné à [taps].
  Future<void> start() async {
    if (!_supported || _subscriptions.isNotEmpty) return;
    _subscriptions
      ..add(Push.instance.addOnNewToken(_register))
      ..add(Push.instance.addOnNotificationTap((data) => _taps.add(targetFor(data['deep_link']))));
    try {
      final launch = await Push.instance.notificationTapWhichLaunchedAppFromTerminated;
      if (launch != null) _taps.add(targetFor(launch['deep_link']));
      if (await isAuthorized()) await _registerCurrent();
    } catch (e) {
      debugPrint('Notifications : démarrage impossible ($e)');
    }
  }

  Future<UNAuthorizationStatus?> _status() async {
    if (!_supported) return null;
    try {
      return (await Push.instance.getNotificationSettings()).authorizationStatus;
    } catch (_) {
      return null;
    }
  }

  /// iOS n'a encore jamais posé la question : on peut proposer les notifications.
  Future<bool> canAsk() async => await _status() == UNAuthorizationStatus.notDetermined;

  Future<bool> isAuthorized() async {
    final s = await _status();
    return s == UNAuthorizationStatus.authorized ||
        s == UNAuthorizationStatus.provisional ||
        s == UNAuthorizationStatus.ephemeral;
  }

  /// Affiche la demande d'iOS ; inscrit l'iPhone si l'utilisateur accepte.
  Future<bool> requestPermission() async {
    if (!_supported) return false;
    final granted = await Push.instance.requestPermission(carPlay: false, announcement: false);
    if (granted) await _registerCurrent();
    return granted;
  }

  Future<void> _registerCurrent() async {
    try {
      Push.instance.registerForRemoteNotifications();
      final token = await Push.instance.token.timeout(const Duration(seconds: 10));
      if (token != null) await _register(token);
    } catch (e) {
      debugPrint('Notifications : inscription impossible ($e)');
    }
  }

  Future<void> _register(String token) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return;
    _token = token;
    try {
      await _db.rpc('register_device_token', params: {'p_token': token, 'p_platform': 'ios'});
      final tz = timezoneFor(DateTime.now().timeZoneOffset);
      if (tz != null) {
        await _db.from('notification_preferences').upsert({'user_id': uid, 'timezone': tz});
      }
    } catch (e) {
      debugPrint('Notifications : enregistrement refusé ($e)');
    }
  }

  /// À la déconnexion : cet iPhone ne reçoit plus les alertes de ce compte.
  Future<void> unregister() async {
    final token = _token ?? (_supported ? await Push.instance.token.catchError((_) => null) : null);
    if (token == null) return;
    try {
      await _db.rpc('revoke_device_token', params: {'p_token': token, 'p_platform': 'ios'});
    } catch (_) {}
  }

  Future<NotificationPrefs> loadPrefs() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return const NotificationPrefs(reminders: true, marketing: false);
    final row = await _db
        .from('notification_preferences')
        .select('scan_reminders_enabled, marketing_opt_in')
        .eq('user_id', uid)
        .maybeSingle();
    return NotificationPrefs(
      reminders: row?['scan_reminders_enabled'] != false,
      marketing: row?['marketing_opt_in'] == true,
    );
  }

  Future<void> savePrefs({bool? reminders, bool? marketing}) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw StateError('Non connecté');
    await _db.from('notification_preferences').upsert({
      'user_id': uid,
      if (reminders != null) 'scan_reminders_enabled': reminders,
      if (marketing != null) 'marketing_opt_in': marketing,
    });
  }
}
