import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_client.dart';

/// Authentification par lien magique (OTP e-mail) — pas de mot de passe à gérer.
class AuthRepository {
  Future<void> sendMagicLink(String email) async {
    await supabase.auth.signInWithOtp(
      email: email,
      emailRedirectTo: 'io.fakt://login-callback',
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
