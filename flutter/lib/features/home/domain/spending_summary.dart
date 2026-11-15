// Agrégation PURE des dépenses scannées, par catégorie (aucune dépendance
// Flutter/réseau) → testable (voir test/spending_summary_test.dart).
//
// Honnêteté (docs/04) : on n'invente rien. `scannedTotal` = somme réelle des
// montants TTC scannés. `annualizedEstimate` = projection 12 mois UNIQUEMENT
// quand c'est dérivable (abonnement mensuel connu, ou total + période) ; sinon
// on retombe sur le total tel quel (une occurrence), sans extrapoler à l'aveugle.

class CategorySpending {
  final String category;
  final double scannedTotal;
  final double annualizedEstimate;
  final int count;

  /// Fournisseur le plus représenté de la catégorie (`providers.name`), quand la
  /// facture en porte un : c'est lui qui donne le logo de la ligne d'accueil.
  /// `null` quand la source est inconnue — jamais un nom inventé.
  final String? providerName;

  const CategorySpending({
    required this.category,
    required this.scannedTotal,
    required this.annualizedEstimate,
    required this.count,
    this.providerName,
  });
}

class SpendingSummary {
  final List<CategorySpending>
  byCategory; // trié par estimation annualisée décroissante
  final double totalScanned;
  final double totalAnnualized;
  const SpendingSummary({
    required this.byCategory,
    required this.totalScanned,
    required this.totalAnnualized,
  });

  bool get isEmpty => byCategory.isEmpty;
}

double _asDouble(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0;
  return 0;
}

/// Fournisseur le plus fréquent d'une catégorie (à égalité : le premier vu).
String? _topProvider(Map<String, int>? counts) {
  if (counts == null || counts.isEmpty) return null;
  var best = counts.keys.first;
  for (final entry in counts.entries) {
    if (entry.value > counts[best]!) best = entry.key;
  }
  return best;
}

/// Nombre de jours de la période (défaut 30 si inconnue/incohérente).
int _periodDays(Object? start, Object? end) {
  final s = start is String ? DateTime.tryParse(start) : null;
  final e = end is String ? DateTime.tryParse(end) : null;
  if (s != null && e != null) {
    final d = e.difference(s).inDays;
    if (d > 0) return d;
  }
  return 30;
}

/// Estimation annualisée d'une facture (best-effort, conservatrice).
double annualizeBill(Map<String, dynamic> bill) {
  final monthly = _asDouble(bill['subscription_monthly']);
  if (monthly > 0) return monthly * 12;
  final total = _asDouble(bill['total_amount_incl_tax']);
  if (total <= 0) return 0;
  if (bill['period_start'] != null && bill['period_end'] != null) {
    final days = _periodDays(bill['period_start'], bill['period_end']);
    return total * (365 / days);
  }
  return total; // pas de période -> une occurrence, pas d'extrapolation hasardeuse
}

/// Construit la synthèse des dépenses à partir des factures brutes (lignes DB).
SpendingSummary buildSpendingSummary(List<Map<String, dynamic>> bills) {
  final scanned = <String, double>{};
  final annual = <String, double>{};
  final counts = <String, int>{};
  final providers = <String, Map<String, int>>{};

  for (final b in bills) {
    final cat = (b['category'] ?? 'autre').toString();
    scanned[cat] = (scanned[cat] ?? 0) + _asDouble(b['total_amount_incl_tax']);
    annual[cat] = (annual[cat] ?? 0) + annualizeBill(b);
    counts[cat] = (counts[cat] ?? 0) + 1;
    final name = (b['provider_name'] as String?)?.trim();
    if (name != null && name.isNotEmpty) {
      final byProvider = providers.putIfAbsent(cat, () => <String, int>{});
      byProvider[name] = (byProvider[name] ?? 0) + 1;
    }
  }

  final list =
      scanned.keys
          .map(
            (c) => CategorySpending(
              category: c,
              scannedTotal: scanned[c] ?? 0,
              annualizedEstimate: annual[c] ?? 0,
              count: counts[c] ?? 0,
              providerName: _topProvider(providers[c]),
            ),
          )
          .toList()
        ..sort((a, b) => b.annualizedEstimate.compareTo(a.annualizedEstimate));

  double totalScanned = 0, totalAnnual = 0;
  for (final e in list) {
    totalScanned += e.scannedTotal;
    totalAnnual += e.annualizedEstimate;
  }

  return SpendingSummary(
    byCategory: list,
    totalScanned: totalScanned,
    totalAnnualized: totalAnnual,
  );
}
