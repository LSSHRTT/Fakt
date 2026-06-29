import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_client.dart';

/// Authentification par code à 6 chiffres (OTP e-mail) — pas de mot de passe,
/// pas de lien magique fragile (rebond Safari / localhost sur mobile).
class AuthRepository {
  /// Envoie un code de connexion à 6 chiffres par e-mail.
  Future<void> sendCode(String email) async {
    await supabase.auth.signInWithOtp(
      email: email,
      // Pas d'`emailRedirectTo` : on veut un code, pas un lien à cliquer.
      shouldCreateUser: true,
    );
  }

  /// Vérifie le code saisi par l'utilisateur et ouvre la session.
  Future<void> verifyCode(String email, String code) async {
    await supabase.auth.verifyOTP(
      email: email,
      token: code.trim(),
      type: OtpType.email,
    );
  }

  Future<void> signOut() => supabase.auth.signOut();

  Session? get currentSession => supabase.auth.currentSession;

  /// Enregistre/maj le profil (code postal nécessaire à la comparaison marché).
  Future<void> saveProfile({String? fullName, required String postalCode}) async {
    final uid = supabase.auth.currentUser!.id;
    await supabase.from('profiles').upsert({
      'id': uid,
      'full_name': fullName,
      'postal_code': postalCode,
    });
  }

  Future<bool> hasProfile() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return false;
    final row = await supabase
        .from('profiles').select('postal_code').eq('id', uid).maybeSingle();
    return row != null && (row['postal_code'] as String?)?.isNotEmpty == true;
  }
}
