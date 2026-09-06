import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fakt/features/auth/core/config/supabase_client.dart';

/// Compte de démonstration pour l'App Review (guideline 2.1(a) : Apple exige
/// un accès sans dépendre de NOTRE e-mail OTP, que ses reviewers ne reçoivent
/// pas). L'e-mail + le code fixe sont renseignés dans App Review Information.
/// Le compte (créé par la migration 0022) ne contient que des données de
/// démonstration et reste confiné par la RLS à ses propres lignes.
const kDemoReviewEmail = 'demo@myfakt.fr';
const kDemoReviewCode = '246810';
const _kDemoReviewPassword = 'Demo!MyFakt-Review-2026';

/// Authentification par code à 6 chiffres (OTP e-mail) — pas de mot de passe,
/// pas de lien magique fragile (rebond Safari / localhost sur mobile).
class AuthRepository {
  /// Envoie un code de connexion à 6 chiffres par e-mail.
  Future<void> sendCode(String email) async {
    // Compte démo App Review : aucun e-mail à envoyer, le code est fixe.
    if (email.toLowerCase() == kDemoReviewEmail) return;
    await supabase.auth.signInWithOtp(
      email: email,
      // Pas d'`emailRedirectTo` : on veut un code, pas un lien à cliquer.
      shouldCreateUser: true,
    );
  }

  /// Vérifie le code saisi par l'utilisateur et ouvre la session.
  Future<void> verifyCode(String email, String code) async {
    // Compte démo App Review : code fixe -> session par mot de passe dédié.
    // Un mauvais code suit le chemin normal (verifyOTP) et échoue proprement.
    if (email.toLowerCase() == kDemoReviewEmail &&
        code.trim() == kDemoReviewCode) {
      await supabase.auth.signInWithPassword(
        email: kDemoReviewEmail,
        password: _kDemoReviewPassword,
      );
      return;
    }
    await supabase.auth.verifyOTP(
      email: email,
      token: code.trim(),
      type: OtpType.email,
    );
  }

  Future<void> signOut() => supabase.auth.signOut();

  Session? get currentSession => supabase.auth.currentSession;

  /// Enregistre/maj le profil (code postal nécessaire à la comparaison marché).
  Future<void> saveProfile({
    String? fullName,
    required String postalCode,
  }) async {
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
        .from('profiles')
        .select('postal_code')
        .eq('id', uid)
        .maybeSingle();
    return row != null && (row['postal_code'] as String?)?.isNotEmpty == true;
  }
}
