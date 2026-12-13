import 'package:flutter/services.dart';

/// Jeton APNs brut de l'iPhone, pour les notifications envoyées par Supabase.
class ApnsToken {
  ApnsToken._();
  static const _channel = MethodChannel('apns_token');

  /// Demande l'autorisation (une seule fois, iOS se souvient de la réponse)
  /// puis renvoie le jeton en hexadécimal, ou null si l'utilisateur refuse.
  static Future<String?> request() => _channel.invokeMethod<String>('requestToken');

  /// 'authorized', 'denied', 'notDetermined', 'provisional' ou 'ephemeral'.
  static Future<String> status() async => await _channel.invokeMethod<String>('status') ?? 'notDetermined';
}
