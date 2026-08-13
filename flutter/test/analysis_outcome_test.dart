// Tests de la logique d'interprétation du scan (parseAnalysis).
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/extraction/domain/bill.dart';
import 'package:fakt/features/scan/domain/analysis_outcome.dart';

Map<String, dynamic> _result({
  String? billId = 'b1',
  String? status,
  double conf = 0.9,
  Map<String, dynamic>? comparison,
  bool wrapRaw = true,
}) {
  final billJson = {
    'schema_version': '1.0',
    'category': 'telecom_mobile',
    'billing': {'total_amount_incl_tax': 24.99},
    'confidence': {'overall': conf, 'total_amount': conf},
  };
  final extract = <String, dynamic>{
    'bill_id': billId,
    if (status != null) 'status': status,
    if (wrapRaw) 'raw_extraction': billJson else ...billJson,
  };
  return {
    'bill_id': billId,
    'extract': extract,
    'comparison': comparison ?? {'comparison_available': false},
  };
}

void main() {
  test('parse une analyse standard (raw_extraction présent)', () {
    final o = parseAnalysis(_result());
    expect(o.billId, 'b1');
    expect(o.bill.category, BillCategory.telecom_mobile);
    expect(o.bill.billing.totalAmountInclTax, 24.99);
    expect(o.needsReview, isFalse);
  });

  test('fallback si raw_extraction absent (JSON facture à plat)', () {
    final o = parseAnalysis(_result(wrapRaw: false));
    expect(o.bill.category, BillCategory.telecom_mobile);
    expect(o.bill.billing.totalAmountInclTax, 24.99);
  });

  test('needsReview vrai si statut needs_review', () {
    final o = parseAnalysis(_result(status: 'needs_review'));
    expect(o.needsReview, isTrue);
  });

  test('needsReview vrai si confiance montant < 0.6', () {
    final o = parseAnalysis(_result(conf: 0.4));
    expect(o.needsReview, isTrue);
  });

  test('comparaison disponible correctement parsée', () {
    final o = parseAnalysis(
      _result(
        comparison: {
          'comparison_available': true,
          'savings_vs_avg': 120,
          'is_well_positioned': false,
        },
      ),
    );
    expect(o.comparison.comparisonAvailable, isTrue);
    expect(o.comparison.savingsVsAvg, 120);
  });

  test('comparaison manquante -> indisponible par défaut', () {
    final r = _result();
    r.remove('comparison');
    final o = parseAnalysis(r);
    expect(o.comparison.comparisonAvailable, isFalse);
  });
}
