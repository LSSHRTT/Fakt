/// Configuration injectée au build :
///   flutter build ipa --dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=…
/// Rien n'est lu depuis un fichier au démarrage : pas d'asset manquant possible.
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isValid =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;

  static const siteUrl = 'https://myfakt.fr';
  static const cguUrl = '$siteUrl/cgu';
  static const privacyUrl = '$siteUrl/confidentialite';
  static const supportUrl = '$siteUrl/support';
}
