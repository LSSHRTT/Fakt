import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Initialise Supabase au démarrage. Les clés viennent de .env (jamais en dur).
Future<void> initSupabase() async {
  await dotenv.load(fileName: '.env');
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    // anonKey reste fonctionnel ; migrer vers `publishableKey` (clé sb_publishable_…)
    // lors de l'adoption du nouveau format de clés Supabase.
    // ignore: deprecated_member_use
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
}

SupabaseClient get supabase => Supabase.instance.client;
