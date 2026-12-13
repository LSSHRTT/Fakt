import 'dart:io' show Platform;

import 'package:apns_token/apns_token.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Notifications push (offre moins chère, rappel du mois, fin d'engagement)
/// et demande d'avis App Store.
class NotificationService {
  NotificationService._();

  static bool get _ios => Platform.isIOS;

  /// L'utilisateur n'a encore jamais répondu à la demande d'autorisation.
  static Future<bool> canAsk() async {
    if (!_ios) return false;
    try {
      return await ApnsToken.status() == 'notDetermined';
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Demande l'autorisation puis inscrit l'iPhone. Renvoie false si refusé.
  static Future<bool> enable() async {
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
