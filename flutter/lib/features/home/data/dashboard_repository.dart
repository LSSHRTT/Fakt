import '../../../core/config/supabase_client.dart';
import '../domain/spending_summary.dart';

/// Synthèse pour le tableau de bord d'accueil : total des économies repérées
/// (somme des `savings_actions`), nombre de factures, suivi des dépenses par
/// catégorie et prénom de l'utilisateur. Données réelles (RLS), jamais inventées.
class DashboardSummary {
  final num totalSavings;
  final int billCount;
  final SpendingSummary spending;
  final String? firstName;
  const DashboardSummary(
    this.totalSavings,
    this.billCount, {
    required this.spending,
    this.firstName,
  });
}

class DashboardRepository {
  Future<DashboardSummary> fetch() async {
    final actions = await supabase
        .from('savings_actions')
        .select('estimated_savings');
    num total = 0;
    for (final row in (actions as List)) {
      final v = row['estimated_savings'];
      if (v is num) total += v;
    }

    // Factures : sert au comptage ET au suivi des dépenses par catégorie.
    final billRows = await supabase
        .from('bills')
        .select(
          'category, total_amount_incl_tax, subscription_monthly, period_start, period_end',
        );
    final bills = List<Map<String, dynamic>>.from(billRows as List);
    final spending = buildSpendingSummary(bills);

    // Prénom (best-effort) : premier mot de full_name.
    String? firstName;
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid != null) {
        final p = await supabase
            .from('profiles')
            .select('full_name')
            .eq('id', uid)
            .maybeSingle();
        final full = (p?['full_name'] as String?)?.trim();
        if (full != null && full.isNotEmpty) {
          firstName = full.split(RegExp(r'\s+')).first;
        }
      }
    } catch (_) {
      /* non bloquant */
    }

    return DashboardSummary(
      total,
      bills.length,
      spending: spending,
      firstName: firstName,
    );
  }
}
