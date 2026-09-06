import 'package:fakt/features/price_watch/core/config/supabase_client.dart';

/// Accès aux factures passées d'une catégorie pour la détection de hausse de
/// prix. I/O seulement : la décision est PURE (core/price_watch/price_increase).
class PriceWatchRepository {
  /// Historique récent d'une catégorie (colonnes nécessaires à la normalisation
  /// mensuelle). Limité aux 24 dernières factures (largement suffisant), RLS
  /// garantit qu'on ne voit que les siennes.
  Future<List<Map<String, dynamic>>> historyForCategory(String category) async {
    try {
      final rows = await supabase
          .from('bills')
          .select(
            'id, category, provider_raw_name, total_amount_incl_tax, '
            'subscription_monthly, period_start, period_end, issue_date, created_at',
          )
          .eq('category', category)
          .order('created_at', ascending: false)
          .limit(24);
      return List<Map<String, dynamic>>.from(rows);
    } catch (_) {
      return const []; // hors-ligne / erreur : pas d'alerte plutôt qu'une fausse alerte
    }
  }
}
