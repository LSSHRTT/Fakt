import 'package:fakt/core/config/supabase_client.dart';

/// Accès au statut premium de l'utilisateur (colonne `profiles.is_premium`).
///
/// Sera alimenté par le webhook de facturation (App Store / RevenueCat). En
/// attendant l'intégration des achats, `isPremium()` reflète la colonne DB
/// (false par défaut) — ce qui permet déjà de gater les fonctionnalités
/// premium comme la re-consultation de l'historique.
class PremiumService {
  PremiumService._();
  static final PremiumService instance = PremiumService._();

  bool? _cache;

  /// Statut premium (mis en cache pour la session). `refresh` force la relecture.
  Future<bool> isPremium({bool refresh = false}) async {
    if (_cache != null && !refresh) return _cache!;
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return _cache = false;
    try {
      final row = await supabase
          .from('profiles')
          .select('is_premium')
          .eq('id', uid)
          .maybeSingle();
      return _cache = (row?['is_premium'] == true);
    } catch (_) {
      // En cas d'erreur réseau, on reste prudent : non premium.
      return _cache = false;
    }
  }

  /// À appeler à la déconnexion pour ne pas fuiter l'état entre comptes.
  void clear() => _cache = null;
}
