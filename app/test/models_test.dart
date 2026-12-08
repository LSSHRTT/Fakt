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

  test('Comparison : économie et offres', () {
    final c = Comparison.fromJson({
      'comparison_available': true,
      'annual_cost_user': 1200,
      'market_avg_annual': 1000,
      'savings_vs_avg': 200,
      'savings_vs_best': 310.4,
      'is_well_positioned': false,
      'best_offers': [
        {'name': 'Fournisseur A', 'url': 'https://a.fr', 'monthly_price': '19.99', 'highlight': true},
        'invalide',
      ],
    });
    expect(c.hasSavings, isTrue);
    expect(c.bestSavings, 310.4);
    expect(c.offers, hasLength(1));
    expect(c.offers.first.monthlyPrice, 19.99);
  });

  test('Comparison indisponible', () {
    final c = Comparison.fromJson({'comparison_available': false, 'reason': 'no_ref'});
    expect(c.hasSavings, isFalse);
    expect(c.offers, isEmpty);
  });
}
