import '../../extraction/domain/bill.dart';

/// Une offre à considérer (fournisseur) renvoyée par compare-bill.
/// Sites officiels vérifiés (prix indicatifs) — jamais d'URL inventée.
class SuggestedOffer {
  final String name;
  final String? url;
  const SuggestedOffer(this.name, this.url);
}

/// Résultat interprété d'une analyse de facture, prêt pour l'UI.
class AnalysisOutcome {
  final String? billId;
  final Bill bill;
  final ComparisonResult comparison;
  final bool needsReview;
  final List<SuggestedOffer> offers;

  const AnalysisOutcome({
    required this.billId,
    required this.bill,
    required this.comparison,
    required this.needsReview,
    this.offers = const [],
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
      (result['comparison'] as Map?) ?? const {'comparison_available': false});
  final comparison = ComparisonResult.fromJson(compMap);

  // Offres à considérer (renvoyées par compare-bill quand il y a une économie).
  final offers = ((compMap['suggested_providers'] as List?) ?? const [])
      .whereType<Map>()
      .map((m) => SuggestedOffer(
            (m['name'] ?? '').toString(),
            (m['url'] as String?)?.isNotEmpty == true ? m['url'] as String : null,
          ))
      .where((o) => o.name.isNotEmpty)
      .toList();

  final needsReview = extract['status'] == 'needs_review' || bill.confidence.totalAmount < 0.6;

  return AnalysisOutcome(
    billId: billId,
    bill: bill,
    comparison: comparison,
    needsReview: needsReview,
    offers: offers,
  );
}
