import 'package:fakt/features/referral/core/config/supabase_client.dart';
import 'package:fakt/features/referral/core/premium/premium_service.dart';

/// Erreur de parrainage présentable à l'utilisateur.
class ReferralException implements Exception {
  final String message;
  ReferralException(this.message);
  @override
  String toString() => message;
}

/// Accès parrainage : mon code, nombre de filleuls, et validation d'un code.
class ReferralRepository {
  /// Mon code de parrainage (colonne profiles.referral_code, générée en base).
  Future<String?> myCode() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await supabase
        .from('profiles')
        .select('referral_code')
        .eq('id', uid)
        .maybeSingle();
    return row?['referral_code'] as String?;
  }

  /// Nombre d'amis que j'ai parrainés (lignes referrals où je suis le parrain).
  Future<int> friendsReferred() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return 0;
    try {
      final rows = await supabase
          .from('referrals')
          .select('id')
          .eq('referrer_id', uid);
      return (rows as List).length;
    } catch (_) {
      return 0;
    }
  }

  /// Ai-je déjà été parrainé ? (referred_by non nul)
  Future<bool> alreadyReferred() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return false;
    final row = await supabase
        .from('profiles')
        .select('referred_by')
        .eq('id', uid)
        .maybeSingle();
    return row?['referred_by'] != null;
  }

  /// Valide un code de parrainage (Edge Function). Récompense les deux côtés.
  /// Lance [ReferralException] avec un message lisible en cas d'échec.
  Future<void> redeem(String code) async {
    try {
      final res = await supabase.functions.invoke(
        'redeem-referral',
        body: {'code': code},
      );
      final data = res.data;
      if (data is Map && data['ok'] == true) {
        await PremiumService.instance.isPremium(
          refresh: true,
        ); // reflète le bonus
        return;
      }
      throw ReferralException(
        _messageFor((data is Map ? data['error'] : null)?.toString()),
      );
    } on ReferralException {
      rethrow;
    } catch (_) {
      throw ReferralException(
        'Impossible de valider ce code. Vérifie ta connexion et réessaie.',
      );
    }
  }

  String _messageFor(String? error) {
    switch (error) {
      case 'invalid_code':
        return 'Ce code n\'a pas le bon format.';
      case 'unknown_code':
        return 'Ce code de parrainage n\'existe pas.';
      case 'self_referral':
        return 'Tu ne peux pas utiliser ton propre code 😉';
      case 'already_referred':
        return 'Tu as déjà utilisé un code de parrainage.';
      default:
        return 'Impossible de valider ce code pour le moment.';
    }
  }
}
