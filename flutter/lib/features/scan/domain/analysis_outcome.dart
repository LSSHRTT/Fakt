import 'package:fakt/features/scan/extraction/domain/bill.dart';

/// Une offre du moment (fournisseur) renvoyée par compare-bill.
/// Sites officiels vérifiés (prix indicatifs) — jamais d'URL/tarif inventé.
class SuggestedOffer {
  final String name;
  final String? url;
  final String? label; // descripteur d'offre (ex. « Forfait 5G »)
  final double? monthlyPrice; // prix mensuel si sourcé, sinon null
  final bool highlight; // offre mise en avant
  const SuggestedOffer(
    this.name,
    this.url, {
    this.label,
    this.monthlyPrice,
    this.highlight = false,
  });
}

/// Comment présenter les offres selon la comparaison (miroir de comparison.ts).
enum OffersFraming { savings, alreadyGood, info }

OffersFraming _framingFrom(String? s) {
  switch (s) {
    case 'savings':
      return OffersFraming.savings;
    case 'already_good':
      return OffersFraming.alreadyGood;
    default:
      return OffersFraming.info;
  }
}

/// Résultat interprété d'une analyse de facture, prêt pour l'UI.
class AnalysisOutcome {
  final String? billId;
  final Bill bill;
  final ComparisonResult comparison;
  final bool needsReview;
  final List<SuggestedOffer> offers;
  final OffersFraming offersFraming;

  const AnalysisOutcome({
    required this.billId,
    required this.bill,
    required this.comparison,
    required this.needsReview,
    this.offers = const [],
    this.offersFraming = OffersFraming.info,
  });
}

/// Transforme la réponse brute de `ScanRepository.analyze()` en objets typés.
/// Logique pure (pas de réseau) -> testable. Utilisée par ScanScreen.
///
/// `result` attendu : { 'bill_id': String?, 'extract': Map, 'comparison': Map }
/// où `extract` contient soit `raw_extraction` (le JSON du contrat v1.0), soit
/// directement le JSON de la facture.
AnalysisOutcome parseAnalysis(Map<String, dynamic> result) {
  final extract = (result['extract'] as Map?) ?? const {};
  final billId = result['bill_id'] as String?;

  final rawBill = (extract['raw_extraction'] as Map?) ?? extract;
  final bill = Bill.fromJson(Map<String, dynamic>.from(rawBill));

  final compMap = Map<String, dynamic>.from(
    (result['comparison'] as Map?) ?? const {'comparison_available': false},
  );
  final comparison = ComparisonResult.fromJson(compMap);

  // Offres du moment : `best_offers` (nouveau, enrichi) sinon `suggested_providers`
  // (compat). Renvoyées même quand l'utilisateur est bien placé (framing adapté).
  final rawOffers =
      (compMap['best_offers'] as List?) ??
      (compMap['suggested_providers'] as List?) ??
      const [];
  final offers = rawOffers
      .whereType<Map>()
      .map(
        (m) => SuggestedOffer(
          (m['name'] ?? '').toString(),
          (m['url'] as String?)?.isNotEmpty == true ? m['url'] as String : null,
          label: (m['label'] as String?)?.isNotEmpty == true
              ? m['label'] as String
              : null,
          monthlyPrice: (m['monthly_price'] as num?)?.toDouble(),
          highlight: m['highlight'] == true,
        ),
      )
      .where((o) => o.name.isNotEmpty)
      .toList();

  final framing = _framingFrom(compMap['offers_framing'] as String?);

  final needsReview =
      extract['status'] == 'needs_review' || bill.confidence.totalAmount < 0.6;

  return AnalysisOutcome(
    billId: billId,
    bill: bill,
    comparison: comparison,
    needsReview: needsReview,
    offers: offers,
    offersFraming: framing,
  );
}
