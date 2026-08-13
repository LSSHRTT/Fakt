// Détection PURE d'une hausse de prix (aucune dépendance Flutter/réseau) →
// testable (voir test/price_increase_test.dart).
//
// Principe : on compare la facture courante à la facture PRÉCÉDENTE de la même
// catégorie (historique de l'utilisateur), sur une base MENSUELLE normalisée.
// Honnêteté (docs/04) : on ne compare que des montants réellement comparables
// (même méthode de normalisation) et on n'alerte qu'au-delà de seuils
// significatifs → pas de fausse alerte sur du bruit d'arrondi.

/// Méthode de normalisation d'un montant en équivalent mensuel. On ne compare
/// deux factures QUE si elles partagent la même base (sinon on comparerait des
/// choux et des carottes, ex. un total bimestriel vs un abonnement mensuel).
enum PriceBasis {
  /// Abonnement mensuel explicite (`subscription_monthly`).
  subscription,

  /// Total ramené au mois via la période de facturation.
  periodNormalized,

  /// Total brut (catégories sans période, ex. mobile/assurance : 1 facture ≈ 1 mois).
  rawTotal,
}

class MonthlyAmount {
  final double value;
  final PriceBasis basis;
  const MonthlyAmount(this.value, this.basis);
}

/// Résultat d'une détection de hausse.
class PriceIncrease {
  final String category;
  final double previousMonthly;
  final double currentMonthly;
  final DateTime? previousDate;
  final String? previousProvider;

  const PriceIncrease({
    required this.category,
    required this.previousMonthly,
    required this.currentMonthly,
    this.previousDate,
    this.previousProvider,
  });

  /// Hausse mensuelle en euros (toujours > 0 quand l'objet existe).
  double get deltaMonthly => currentMonthly - previousMonthly;

  /// Hausse annualisée (× 12), utile pour le discours produit.
  double get deltaAnnual => deltaMonthly * 12;

  /// Hausse en proportion (0.10 = +10 %).
  double get deltaPct =>
      previousMonthly > 0 ? deltaMonthly / previousMonthly : 0;
}

double _asDouble(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0;
  return 0;
}

DateTime? _asDate(Object? v) {
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  return null;
}

/// Nombre de jours de la période (null si inconnue/incohérente).
int? _periodDays(Object? start, Object? end) {
  final s = _asDate(start);
  final e = _asDate(end);
  if (s != null && e != null) {
    final d = e.difference(s).inDays;
    if (d > 0) return d;
  }
  return null;
}

/// Date de référence d'une facture : fin de période, sinon émission, sinon création.
DateTime? billDate(Map<String, dynamic> bill) =>
    _asDate(bill['period_end']) ??
    _asDate(bill['issue_date']) ??
    _asDate(bill['created_at']);

/// Équivalent mensuel d'une facture (avec sa base), ou null si non normalisable.
MonthlyAmount? monthlyEquivalent(Map<String, dynamic> bill) {
  final monthly = _asDouble(bill['subscription_monthly']);
  if (monthly > 0) return MonthlyAmount(monthly, PriceBasis.subscription);

  final total = _asDouble(bill['total_amount_incl_tax']);
  if (total <= 0) return null;

  final days = _periodDays(bill['period_start'], bill['period_end']);
  if (days != null) {
    return MonthlyAmount(total * (30 / days), PriceBasis.periodNormalized);
  }
  return MonthlyAmount(total, PriceBasis.rawTotal);
}

/// `candidate` est-il plus récent que `currentBest` ? Une date connue prime sur
/// une date inconnue.
bool _moreRecent(DateTime? candidate, DateTime? currentBest) {
  if (candidate == null) return false;
  if (currentBest == null) return true;
  return candidate.isAfter(currentBest);
}

/// Détecte une hausse de prix de la facture `current` par rapport à la facture
/// PRÉCÉDENTE de la même catégorie dans `history`.
///
/// Garde-fous :
///  - comparaison uniquement entre montants de MÊME base (`PriceBasis`) ;
///  - seuils : hausse ≥ `minPct` (défaut +5 %) ET ≥ `minAbs` €/mois (défaut 1 €) ;
///  - on ne regarde que les factures STRICTEMENT antérieures (date < courante).
///
/// Renvoie `null` s'il n'y a pas de comparaison fiable ou pas de hausse notable.
PriceIncrease? detectIncrease({
  required Map<String, dynamic> current,
  required List<Map<String, dynamic>> history,
  double minPct = 0.05,
  double minAbs = 1.0,
}) {
  final category = (current['category'] ?? '').toString();
  if (category.isEmpty) return null;

  final cur = monthlyEquivalent(current);
  if (cur == null) return null;

  final curDate = billDate(current);
  final curId = current['id'];

  Map<String, dynamic>? best;
  MonthlyAmount? bestAmount;
  DateTime? bestDate;

  for (final b in history) {
    if ((b['category'] ?? '').toString() != category) {
      continue;
    }
    if (curId != null && b['id'] == curId) {
      continue;
    } // exclut la facture courante

    final amount = monthlyEquivalent(b);
    if (amount == null || amount.basis != cur.basis) {
      continue;
    } // bases comparables uniquement

    final d = billDate(b);
    // Antériorité stricte quand les deux dates sont connues.
    if (curDate != null && d != null && !d.isBefore(curDate)) {
      continue;
    }

    // Garde la plus récente des factures antérieures. Une date connue prime sur
    // une date inconnue (jugée plus ancienne).
    if (best == null || _moreRecent(d, bestDate)) {
      best = b;
      bestAmount = amount;
      bestDate = d;
    }
  }

  if (best == null || bestAmount == null) return null;

  final prev = bestAmount.value;
  final delta = cur.value - prev;
  if (prev <= 0) return null;
  if (delta < minAbs) return null;
  if (delta / prev < minPct) return null;

  return PriceIncrease(
    category: category,
    previousMonthly: prev,
    currentMonthly: cur.value,
    previousDate: bestDate,
    previousProvider: (best['provider_raw_name'] as String?)?.isNotEmpty == true
        ? best['provider_raw_name'] as String
        : null,
  );
}
