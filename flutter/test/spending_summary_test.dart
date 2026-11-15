// Tests de la logique pure d'agrégation des dépenses.
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

void main() {
  group('annualizeBill', () {
    test('abonnement mensuel -> x12', () {
      expect(annualizeBill({'subscription_monthly': 20}), 240);
    });

    test('total + période -> extrapolation 365 j', () {
      final v = annualizeBill({
        'total_amount_incl_tax': 100,
        'period_start': '2026-01-01',
        'period_end': '2026-01-31', // 30 j
      });
      expect(v, closeTo(100 * (365 / 30), 1e-6));
    });

    test('total sans période -> pas d\'extrapolation (occurrence unique)', () {
      expect(annualizeBill({'total_amount_incl_tax': 80}), 80);
    });

    test('rien d\'exploitable -> 0', () {
      expect(annualizeBill({}), 0);
    });
  });

  group('buildSpendingSummary', () {
    test('agrège par catégorie et trie par estimation décroissante', () {
      final s = buildSpendingSummary([
        {'category': 'telecom_mobile', 'subscription_monthly': 20}, // 240/an
        {'category': 'electricite', 'subscription_monthly': 60}, // 720/an
        {
          'category': 'telecom_mobile',
          'subscription_monthly': 10,
        }, // +120 -> 360/an
      ]);
      expect(s.byCategory.first.category, 'electricite');
      expect(s.byCategory.first.annualizedEstimate, 720);
      final mobile = s.byCategory.firstWhere(
        (e) => e.category == 'telecom_mobile',
      );
      expect(mobile.annualizedEstimate, 360);
      expect(mobile.count, 2);
      expect(s.totalAnnualized, 1080);
    });

    test('liste vide -> résumé vide', () {
      expect(buildSpendingSummary([]).isEmpty, isTrue);
    });

    test('totalScanned = somme des montants TTC', () {
      final s = buildSpendingSummary([
        {'category': 'gaz', 'total_amount_incl_tax': 50},
        {'category': 'gaz', 'total_amount_incl_tax': 30},
      ]);
      expect(s.totalScanned, 80);
    });

    test('retient le fournisseur le plus fréquent de la catégorie', () {
      final s = buildSpendingSummary([
        {'category': 'electricite', 'subscription_monthly': 60, 'provider_name': 'EDF'},
        {'category': 'electricite', 'subscription_monthly': 55, 'provider_name': 'EDF'},
        {'category': 'electricite', 'subscription_monthly': 40, 'provider_name': 'Engie'},
      ]);
      expect(s.byCategory.single.providerName, 'EDF');
    });

    test('aucun fournisseur connu -> nom nul (rien d\'inventé)', () {
      final s = buildSpendingSummary([
        {'category': 'eau', 'total_amount_incl_tax': 60},
      ]);
      expect(s.byCategory.single.providerName, isNull);
    });
  });
}
