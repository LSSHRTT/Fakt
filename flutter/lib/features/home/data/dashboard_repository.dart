import 'package:fakt/core/config/supabase_client.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

/// Synthèse pour le tableau de bord d'accueil : total des économies repérées
/// (somme des `savings_actions`), nombre de factures, suivi des dépenses par
/// catégorie et prénom de l'utilisateur. Données réelles (RLS), jamais inventées.
class DashboardSummary {
  final num totalSavings;
  final int billCount;
  final SpendingSummary spending;
  final String? firstName;

  /// `true` quand UNE des sources a échoué (RLS, réseau) : on affiche les
  /// vraies valeurs reçues plutôt que de faire échouer toute la page.
  final bool partial;

  const DashboardSummary(
    this.totalSavings,
    this.billCount, {
    required this.spending,
    this.firstName,
    this.partial = false,
  });
}

class DashboardRepository {
  /// Réseau-résilient par bloc : chaque source a sa valeur par défaut —
  /// l'accueil ne reste JAMAIS vide si une seule ressource échoue.
  Future<DashboardSummary> fetch() async {
    num total = 0;
    var savingsOk = true;
    try {
      final actions = await supabase
          .from('savings_actions')
          .select('estimated_savings');
      for (final row in (actions as List)) {
        final v = row['estimated_savings'];
        if (v is num) total += v;
      }
    } catch (_) {
      savingsOk = false;
    }

    // Factures : sert au comptage ET au suivi des dépenses par catégorie.
    var bills = <Map<String, dynamic>>[];
    var spending = const SpendingSummary(
      byCategory: [],
      totalScanned: 0,
      totalAnnualized: 0,
    );
    var billsOk = true;
    try {
      final billRows = await supabase
          .from('bills')
          .select(
            'category, total_amount_incl_tax, subscription_monthly, '
            'period_start, period_end, provider_id',
          );
      bills = List<Map<String, dynamic>>.from(billRows as List);
      bills = await _withProviderNames(bills);
      spending = buildSpendingSummary(bills);
    } catch (_) {
      billsOk = false;
    }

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
      partial: !(savingsOk && billsOk),
    );
  }

  /// Coller le **nom** du fournisseur sur chaque facture, depuis son `id`.
  ///
  /// Sert uniquement à l'affichage (logo de la marque sur l'accueil) : si la
  /// lecture de `providers` échoue, les lignes gardent leur icône de catégorie
  /// et rien d'autre ne casse.
  Future<List<Map<String, dynamic>>> _withProviderNames(
    List<Map<String, dynamic>> bills,
  ) async {
    final ids = <String>{
      for (final b in bills)
        if (b['provider_id'] != null) '${b['provider_id']}',
    };
    if (ids.isEmpty) return bills;

    final names = <String, String>{};
    try {
      final rows = await supabase
          .from('providers')
          .select('id, name')
          .inFilter('id', ids.toList());
      for (final row in (rows as List)) {
        final id = row['id'];
        final name = row['name'];
        if (id != null && name is String && name.trim().isNotEmpty) {
          names['$id'] = name.trim();
        }
      }
    } catch (_) {
      return bills;
    }

    return [
      for (final b in bills)
        {...b, 'provider_name': names['${b['provider_id']}']},
    ];
  }
}
