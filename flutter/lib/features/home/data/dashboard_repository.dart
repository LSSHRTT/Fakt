import '../../../core/config/supabase_client.dart';

/// Synthèse pour le tableau de bord d'accueil : total des économies repérées
/// (somme des `savings_actions`) et nombre de factures analysées. Données
/// réelles de l'utilisateur (RLS), jamais inventées.
class DashboardSummary {
  final num totalSavings;
  final int billCount;
  const DashboardSummary(this.totalSavings, this.billCount);
}

class DashboardRepository {
  Future<DashboardSummary> fetch() async {
    final actions = await supabase.from('savings_actions').select('estimated_savings');
    num total = 0;
    for (final row in (actions as List)) {
      final v = row['estimated_savings'];
      if (v is num) total += v;
    }
    final bills = await supabase.from('bills').select('id');
    return DashboardSummary(total, (bills as List).length);
  }
}
