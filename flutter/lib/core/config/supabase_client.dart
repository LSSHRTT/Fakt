import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Initialise Supabase au démarrage. Les clés viennent de .env (jamais en dur).
Future<void> initSupabase() async {
  await dotenv.load(fileName: '.env');
  final url = (dotenv.env['SUPABASE_URL'] ?? '').trim();
  final anonKey = (dotenv.env['SUPABASE_ANON_KEY'] ?? '').trim();
  // Message explicite (sans les valeurs) plutôt qu'un « Null check » opaque.
  if (url.isEmpty || anonKey.isEmpty) {
    throw StateError(
      'Configuration Supabase incomplète dans .env '
      '(SUPABASE_URL ${url.isEmpty ? 'vide' : 'ok'}, '
      'SUPABASE_ANON_KEY ${anonKey.isEmpty ? 'vide' : 'ok'}).',
    );
  }
  await Supabase.initialize(
    url: url,
    // anonKey reste fonctionnel ; migrer vers `publishableKey` (clé sb_publishable_…)
    // lors de l'adoption du nouveau format de clés Supabase.
    // ignore: deprecated_member_use
    anonKey: anonKey,
  );
}

SupabaseClient get supabase => Supabase.instance.client;
