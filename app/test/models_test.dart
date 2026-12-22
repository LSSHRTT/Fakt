import 'package:fakt/bill_advice.dart';
import 'package:fakt/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('euros formate à la française', () {
    expect(euros(1234.5), '1 234,50 €');
    expect(euros(12), '12,00 €');
    expect(euros(1234567, decimals: 0), '1 234 567 €');
    expect(euros(999.6, decimals: 0), '1 000 €');
  });

  test('frDate', () {
    expect(frDate('2026-03-04'), '04/03/2026');
    expect(frDate(null), isNull);
    expect(frDate('n/a'), isNull);
  });

  test('Bill.fromRow tolère les nombres en texte', () {
    final b = Bill.fromRow({
      'id': 'x',
      'category': 'electricite',
      'provider_raw_name': 'EDF',
      'total_amount_incl_tax': '84.20',
      'period_start': '2026-01-01',
      'period_end': '2026-02-01',
    });
    expect(b.total, 84.2);
    expect(b.title, 'EDF');
    expect(b.period, 'du 01/01/2026 au 01/02/2026');
  });

  test('Le gain correspond à une seule offre vérifiable, hors moyenne du marché', () {
    final json = {
      'recommendation_version': 1,
      'comparison_available': true,
      'reason': 'cheaper_offer',
      'annual_cost_user': 300,
      'savings_vs_avg': 200,
      'savings_vs_best': 60.12,
      'best_offers': [
        {'name': 'Opérateur', 'url': 'https://example.org/offre', 'monthly_price': '19.99',
          'annual_price': 239.88, 'checked_at': '2026-03-01'},
      ],
    };
    final c = Comparison.fromJson(json);
    expect(c.hasSavings, isTrue);
    expect(c.bestSavings, 60.12);
    expect(c.offers.single.monthlyPrice, 19.99);
    for (final fields in <Map<String, dynamic>>[
      {'recommendation_version': null},
      {'reason': 'keep'},
      {'comparison_available': false},
      {'annual_cost_user': 100},
      {'needs_data_volume': true},
      {'best_offers': []},
      {'best_offers': [{'name': 'A'}, {'name': 'B'}]},
      {'best_offers': [{'name': 'A', 'annual_price': 100, 'url': 'javascript:1', 'checked_at': '2026-03-01'}]},
    ]) {
      expect(Comparison.fromJson({...json, ...fields}).hasSavings, isFalse);
    }
  });

  test('Facture annuelle et remboursement distincts, sans identité dans la demande', () {
    final b = Bill.fromRow({
      'id': 'test', 'category': 'electricite', 'total_amount_incl_tax': '1000',
      'period_start': '2025-03-01', 'period_end': '2026-03-01', 'energy_kwh': 4000,
      'raw_extraction': {
        'contract': {'power_kva': 6},
        'customer': {'contract_number': 'PRIVATE'},
        'amounts': {'credit_due': 70.50},
        'consumption': {'energy_hp_kwh': 1000, 'energy_hc_kwh': 3000},
      },
    });
    expect(b.total, 1000);
    expect(b.creditDue, 70.50);
    final request = quoteRequest(b, Comparison.unavailable);
    expect(request, contains('4000 kWh'));
    expect(request, contains('1000 kWh en heures pleines'));
    expect(request, contains('3000 kWh en heures creuses'));
    expect(request, isNot(contains('PRIVATE')));
    expect(request, isNot(contains('70,50')));
  });

  test('Une cotisation familiale donne une demande adaptée', () {
    const b = Bill(id: 'test', category: 'assurance_sante');
    final message = quoteRequest(b, const Comparison(available: false, persons: 4));
    expect(message, contains('4 personne'));
    expect(message, contains('garanties et franchises identiques'));
  });

  test('Comparison indisponible', () {
    final c = Comparison.fromJson({'comparison_available': false, 'reason': 'no_ref'});
    expect(c.hasSavings, isFalse);
    expect(c.offers, isEmpty);
  });
}
