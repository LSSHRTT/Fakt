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

  test('le gain se compte seulement quand le serveur le confirme', () {
    final json = {
      'status': 'overpaying', 'counted': true, 'current': 300, 'gap': 60.12, 'lowest': 239.88, 'highest': 480, 'count': 4,
      'best': {'name': 'Opérateur', 'url': 'https://example.org/offre', 'monthly_price': '19.99', 'annual_price': 239.88, 'checked_at': '2026-03-01'},
      'notes': <String>[], 'known': {'price': 25},
    };
    final c = Comparison.fromJson({'verdict_version': 2, 'verdict': json});
    expect(c.hasSavings, isTrue);
    expect(c.bestSavings, 60.12);
    expect(c.verdict!.best!.monthlyPrice, 19.99);
    for (final fields in <Map<String, Object?>>[
      {'counted': false}, {'counted': null}, {'status': 'well_placed'}, {'status': 'blocked', 'reason': 'no_offer'}, {'gap': 0}, {'best': null},
    ]) {
      final changed = Comparison.fromJson({'verdict': {...json, ...fields}});
      expect(changed.hasSavings, isFalse, reason: '$fields');
      expect(changed.bestSavings, 0);
    }
    // Une moyenne n'est jamais une économie, même si le serveur se trompait.
    final average = Comparison.fromJson({'verdict': {'status': 'above_average', 'counted': true, 'current': 888, 'average': 805, 'gap': 83, 'source': 'INSEE'}});
    expect(average.available, isTrue);
    expect(average.hasSavings, isFalse);
  });

  test('réponses de la personne et lignes de la facture lues, même abîmées', () {
    final b = Bill.fromRow({
      'id': 'x', 'category': 'telecom_internet', 'user_facts': {'box_tech': 'fibre'}, 'data_go': '130', 'insured_persons': 2, 'water_m3': '118',
      'raw_extraction': {
        'consumption': {'annual_kwh': 5200},
        'line_items': [{'label': ' Livebox ', 'amount': '42.99'}, {'label': null, 'amount': 3}, 'abîmé', {'label': 'Remise', 'amount': -5}],
      },
    });
    expect(b.facts, {'box_tech': 'fibre'});
    expect((b.dataGo, b.persons, b.waterM3, b.annualKwh), (130, 2, 118, 5200));
    expect(b.lines.single, (label: 'Livebox', amount: 42.99));
    final old = Bill.fromRow({'id': 'y', 'user_facts': 'abîmé', 'raw_extraction': {'line_items': 'abîmé'}});
    expect(old.facts, isEmpty);
    expect(old.lines, isEmpty);
  });

  test('date tapée à la française', () {
    expect(isoDate('14/03/2026'), '2026-03-14');
    expect(isoDate(' 1/3/2026 '), '2026-03-01');
    for (final text in ['31/02/2026', '14/13/2026', '14/03/26', '2026-03-14', 'demain', '']) {
      expect(isoDate(text), isNull, reason: text);
    }
  });

  test('réponse d’un serveur d’avant, sans verdict : comparaison à relancer', () {
    final c = Comparison.fromJson({'comparison_available': false, 'reason': 'no_ref'});
    expect(c.available, isFalse);
    expect(c.hasSavings, isFalse);
  });
}
