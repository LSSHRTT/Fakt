import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fakt/core/config/supabase_client.dart';
import 'package:fakt/core/router/app_router.dart';

/// Enregistrement APNs sans dépendance Firebase.
///
/// iPhone-only v1 : le canal natif n'est invoqué que sous iOS. Les autres
/// plateformes sont un no-op explicite, afin de ne pas introduire de contrat
/// Android partiel avant qu'une stratégie FCM soit décidée.
class PushTokenService {
  PushTokenService._();
  static final PushTokenService instance = PushTokenService._();

  static const _channel = MethodChannel('fr.myfakt/push_notifications');
  static const _pendingRevocationKey = 'push_pending_revocation_ios';
  static const _allowedRoutes = {
    '/',
    '/scan',
    '/alertes',
    '/premium',
    '/notifications',
  };

  bool _initialized = false;
  String? _lastToken;
  String? _timeZone;
  String? _launchRoute;

  Future<void> init() async {
    if (_initialized || !Platform.isIOS) return;
    _initialized = true;
    _channel.setMethodCallHandler(_handleNativeCall);
    await _flushPendingRevocation();
    try {
      final rawRoute = await _channel.invokeMethod<String>('getLaunchRoute');
      _launchRoute = _safeRoute(rawRoute);
      if (rawRoute != null) await _acknowledgeLaunchRoute();
    } catch (_) {
      // Aucun tap distant en attente ou pont indisponible.
    }
  }

  /// Demande l'enregistrement système, récupère le token courant et le publie.
  /// APNs peut aussi livrer le token plus tard via `tokenRefreshed`.
  Future<void> refresh() async {
    if (!Platform.isIOS) return; // Android : no-op documenté, v1 iPhone-only.
    await init();
    await _flushPendingRevocation();
    try {
      final token = await _channel.invokeMethod<String>('requestRegistration');
      if (token != null && token.isNotEmpty) {
        _lastToken = token;
        await _syncTokenBestEffort(token);
      }
    } catch (_) {
      // Simulateur, entitlement absent ou APNs indisponible : non bloquant.
    }
  }

  Future<String?> currentToken() async {
    if (!Platform.isIOS) return null;
    await init();
    if (_lastToken != null) return _lastToken;
    try {
      _lastToken = await _channel.invokeMethod<String>('getToken');
    } catch (_) {
      return null;
    }
    return _lastToken;
  }

  /// Identifiant IANA fourni par iOS (`Europe/Paris`, etc.).
  Future<String?> localTimeZoneIdentifier() async {
    if (!Platform.isIOS) {
      // Pas de pont Android en v1. L'offset Dart sert uniquement à la migration.
      return null;
    }
    await init();
    try {
      _timeZone = await _channel.invokeMethod<String>('getTimeZone');
    } catch (_) {
      // Le dernier fuseau persisté dans NotificationPrefs prendra le relais.
    }
    return _timeZone;
  }

  /// Révoque le token avant la déconnexion. En cas de coupure réseau, un
  /// tombstone local est conservé et rejoué avant tout nouvel enregistrement.
  Future<void> disableForCurrentUser() async {
    if (!Platform.isIOS) return;
    final token = await currentToken();
    if (token != null && token.isNotEmpty) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_pendingRevocationKey, token);
      if (await _revokeTokenBestEffort(token)) {
        await preferences.remove(_pendingRevocationKey);
      }
    }
    try {
      await _channel.invokeMethod<void>('unregister');
      _lastToken = null;
    } catch (_) {
      // Non bloquant, notamment sur simulateur.
    }
  }

  String? consumeLaunchRoute() {
    final route = _launchRoute;
    _launchRoute = null;
    return route;
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'tokenRefreshed':
        final token = call.arguments as String?;
        if (token == null || token.isEmpty) return;
        _lastToken = token;
        unawaited(_syncTokenBestEffort(token));
      case 'notificationOpened':
        final route = _safeRoute(call.arguments as String?);
        await _acknowledgeLaunchRoute();
        if (route == null) return;
        _launchRoute = route;
        try {
          await appRouter.push(route);
          _launchRoute = null;
        } catch (_) {
          // Le shell consommera la route si le routeur n'est pas encore prêt.
        }
    }
  }

  Future<void> _acknowledgeLaunchRoute() async {
    try {
      await _channel.invokeMethod<void>('acknowledgeLaunchRoute');
    } catch (_) {
      // La route reste conservée côté Dart même si l'acquittement échoue.
    }
  }

  Future<void> _flushPendingRevocation() async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString(_pendingRevocationKey);
    if (token == null || token.isEmpty) return;
    if (await _revokeTokenBestEffort(token)) {
      await preferences.remove(_pendingRevocationKey);
    }
  }

  Future<bool> _revokeTokenBestEffort(String token) async {
    try {
      await supabase.rpc(
        'revoke_device_token',
        params: {'p_token': token, 'p_platform': 'ios'},
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static String? _safeRoute(String? raw) {
    final uri = raw == null ? null : Uri.tryParse(raw);
    if (uri == null || uri.hasScheme || uri.hasAuthority || uri.hasFragment) {
      return null;
    }
    return _allowedRoutes.contains(uri.path) ? uri.toString() : null;
  }

  Future<void> _syncTokenBestEffort(String token) async {
    if (supabase.auth.currentUser == null) return;
    try {
      await supabase.rpc(
        'register_device_token',
        params: {'p_token': token, 'p_platform': 'ios'},
      );
    } catch (_) {
      // Le prochain démarrage ou retour de session retentera la synchronisation.
    }
  }
}
