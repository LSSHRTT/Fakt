import '../../extraction/domain/bill.dart';

/// Résultat interprété d'une analyse de facture, prêt pour l'UI.
class AnalysisOutcome {
  final String? billId;
  final Bill bill;
  final ComparisonResult comparison;
  final bool needsReview;

  const AnalysisOutcome({
    required this.billId,
    required this.bill,
    required this.comparison,
    required this.needsReview,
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

  final comparison = ComparisonResult.fromJson(
    Map<String, dynamic>.from((result['comparison'] as Map?) ?? const {'comparison_available': false}),
  );

  final needsReview = extract['status'] == 'needs_review' || bill.confidence.totalAmount < 0.6;

  return AnalysisOutcome(
    billId: billId,
    bill: bill,
    comparison: comparison,
    needsReview: needsReview,
  );
}
