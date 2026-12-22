import 'package:supabase_flutter/supabase_flutter.dart';
import 'analytics.dart';

/// Compte de démonstration pour l'App Review (Apple ne reçoit pas nos e-mails).
/// Même compte que l'ancienne app (migration 0022), confiné par la RLS.
const kDemoReviewEmail = 'demo@myfakt.fr';
const kDemoReviewCode = '246810';
const _kDemoReviewPassword = 'Demo!MyFakt-Review-2026';

/// Connexion par code à 6 chiffres reçu par e-mail (pas de mot de passe).
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  SupabaseClient get _db => Supabase.instance.client;

  User? get user => _db.auth.currentUser;

  bool _isDemo(String email) => email.trim().toLowerCase() == kDemoReviewEmail;

  Future<void> sendCode(String email) async {
    if (_isDemo(email)) return;
    await _db.auth.signInWithOtp(email: email.trim(), shouldCreateUser: true);
    Analytics.log('login_code_sent');
  }

  Future<void> verifyCode(String email, String code) async {
    if (_isDemo(email) && code.trim() == kDemoReviewCode) {
      await _db.auth.signInWithPassword(
        email: kDemoReviewEmail,
        password: _kDemoReviewPassword,
      );
      return;
    }
    await _db.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: OtpType.email,
    );
    Analytics.log('login_success');
  }

  /// Profil complet = code postal renseigné (sert à la comparaison régionale).
  Future<Map<String, dynamic>?> profile() async {
    final uid = user?.id;
    if (uid == null) return null;
    return _db
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
  }

  Future<bool> hasProfile() async {
    final p = await profile();
    final cp = (p?['postal_code'] as String?)?.trim() ?? '';
    return cp.isNotEmpty;
  }

  Future<void> saveProfile({String? firstName, String? postalCode, String? savingsGoal}) async {
    final uid = user?.id;
    if (uid == null) throw StateError('Non connecté');
    await _db.from('profiles').upsert({
      'id': uid,
      if (firstName != null) 'full_name': firstName.trim(),
      if (postalCode != null) 'postal_code': postalCode.trim(),
    });
    // Enregistré à part : l'objectif est un bonus, il ne doit jamais bloquer l'inscription.
    if (savingsGoal != null) {
      try {
        await _db.from('profiles').update({'savings_goal': savingsGoal}).eq('id', uid);
      } catch (_) {}
    }
  }

  Future<void> signOut() => _db.auth.signOut();

  /// Suppression du compte et de toutes ses données (exigence Apple + RGPD).
  Future<void> deleteAccount() async {
    await _db.functions.invoke('delete-account');
    await _db.auth.signOut();
  }
}
