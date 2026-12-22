import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Mesures d'usage : une ligne par étape clé (ouverture, scan, résultat, Premium…),
/// envoyée sans bloquer l'interface. Aucune donnée de facture, aucun montant précis.
/// Aucun lien avec le compte : un identifiant d'installation aléatoire, renouvelé tous les
/// 13 mois, relie les étapes (mesure d'audience interne, exemptée de consentement par la CNIL).
/// Toute erreur est ignorée : une mesure ne doit jamais gêner l'utilisateur.
class Analytics {
  Analytics._();

  static String? _installId;

  static void log(String event, [Map<String, Object?> props = const {}]) {
    final SupabaseClient client;
    try {
      client = Supabase.instance.client; // absent dans les tests : on ne fait rien.
    } catch (_) {
      return;
    }
    unawaited(_send(client, event, props));
  }

  static Future<void> _send(SupabaseClient client, String event, Map<String, Object?> props) async {
    try {
      await client.from('app_events').insert({
        'event': event,
        'props': props,
        'install_id': await _install(),
        'platform': Platform.isIOS ? 'ios' : (Platform.isAndroid ? 'android' : 'other'),
      });
    } catch (_) {}
  }

  static Future<String> _install() async {
    if (_installId != null) return _installId!;
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('install_id');
    final born = prefs.getInt('install_id_at') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (id == null || now - born > const Duration(days: 395).inMilliseconds) {
      final r = Random.secure();
      final b = List<int>.generate(16, (_) => r.nextInt(256));
      b[6] = (b[6] & 0x0f) | 0x40;
      b[8] = (b[8] & 0x3f) | 0x80;
      final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
      id = '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
      await prefs.setString('install_id', id);
      await prefs.setInt('install_id_at', now);
    }
    return _installId = id;
  }
}
