import 'dart:async';
import 'dart:io' show Platform;

import 'package:apns_token/apns_token.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Notifications push (offre moins chère, rappel du mois, fin d'engagement)
/// et demande d'avis App Store.
class NotificationService {
  NotificationService._();

  static bool get _ios => Platform.isIOS;
  static bool get android => Platform.isAndroid;
  static const _fcm = MethodChannel('fr.myfakt/fcm');
  static String? _lastToken;
  static bool _watchingAuth = false;
  static int _session = 0;

  // Le canal n'existe que si la configuration Firebase est fournie au build.
  // Une configuration absente ne doit ni afficher une offre ni interrompre un scan.
  static Future<T?> _native<T>(String method, [String? user]) async {
    try {
      return await _fcm.invokeMethod<T>(method, user).timeout(
        Duration(seconds: method == 'request' ? 120 : 15),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> _revokeAndroid(SupabaseClient client, String token) async {
    try {
      await client.rpc('revoke_device_token', params: {
        'p_token': token,
        'p_platform': 'android',
      });
    } catch (_) {
      // La suppression chez FCM est également demandée à la déconnexion.
    }
  }

  static void _listenAndroid(SupabaseClient client) {
    if (_watchingAuth) return;
    _watchingAuth = true;
    client.auth.onAuthStateChange.listen((event) {
      if (event.event != AuthChangeEvent.signedOut) return;
      _session++;
      final previous = _lastToken;
      _lastToken = null;
      unawaited(_native<void>('clear'));
      if (previous != null) unawaited(_revokeAndroid(client, previous));
    }, onError: (Object _) {});
  }

  static Future<bool> _syncAndroid({required bool request}) async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser?.id;
      if (user == null) return false;
      _listenAndroid(client);
      final session = _session;
      final token = await _native<String>(request ? 'request' : 'refresh', user);
      if (token == null || token.isEmpty || session != _session || client.auth.currentUser?.id != user) {
        return false;
      }
      final previous = _lastToken;
      _lastToken = token;
      await client.rpc('register_device_token', params: {
        'p_token': token,
        'p_platform': 'android',
      }).timeout(const Duration(seconds: 15));
      if (session != _session || client.auth.currentUser?.id != user) {
        if (_lastToken != token) unawaited(_revokeAndroid(client, token));
        return false;
      }
      if (previous != null && previous != token) unawaited(_revokeAndroid(client, previous));
      return true;
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  static Future<bool> canAskAndroid(String? user) async =>
      user != null && await _native<bool>('canAsk', user) == true;

  /// L'utilisateur n'a encore jamais répondu à la demande d'autorisation.
  static Future<bool> canAsk() async {
    if (android) {
      return canAskAndroid(Supabase.instance.client.auth.currentUser?.id);
    }
    if (!_ios) return false;
    try {
      return await ApnsToken.status() == 'notDetermined';
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Demande l'autorisation puis inscrit l'appareil. Renvoie false si refusé.
  static Future<bool> enable() async {
    if (android) return _syncAndroid(request: true);
    if (!_ios) return false;
    try {
      final token = await ApnsToken.request();
      if (token == null || token.isEmpty) return false;
      await Supabase.instance.client.rpc('register_device_token', params: {
        'p_token': token,
        'p_platform': 'ios',
      });
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Au lancement : si l'utilisateur a déjà accepté, renouvelle l'inscription
  /// (le jeton peut changer après une réinstallation ou une restauration).
  static Future<void> refresh() async {
    if (android) {
      await _syncAndroid(request: false);
      return;
    }
    if (!_ios) return;
    try {
      if (await ApnsToken.status() == 'authorized') await enable();
    } catch (_) {}
  }

  /// Demande d'avis App Store. iOS décide lui-même s'il l'affiche
  /// (3 fois par an au maximum) : on l'appelle seulement après une économie trouvée.
  static Future<void> askReview() async {
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable()) await review.requestReview();
    } catch (_) {}
  }
}
