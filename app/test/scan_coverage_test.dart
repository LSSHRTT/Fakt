import 'package:fakt/models.dart';
import 'package:fakt/screens/result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Bill _bill(Map<String, Object> scan) => Bill.fromRow({
  'id': 'pdf',
  'category': 'electricite',
  'total_amount_incl_tax': 75,
  'energy_kwh': 320,
  'raw_extraction': {
    'contract': {'power_kva': 6, 'option_type': 'base'},
    'scan': scan,
  },
});

Future<void> _show(WidgetTester tester, Bill bill, Comparison comparison) async {
  await tester.pumpWidget(MaterialApp(
    home: ResultScreen(billId: bill.id, bill: bill, comparison: comparison),
  ));
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('une sélection conserve les numéros du PDF et reste comparable', () {
    final bill = _bill({
      'page_count': 32,
      'page_numbers': [2, 8, 9, 21],
      'sources': {
        'amount_ttc': [2, 8],
        'energy_kwh': [9, 21],
        'power_kva': [10],
      },
    });
    expect(bill.partial, isFalse);
    expect(bill.scan!.summary, 'PDF · 4 pages transmises sur 32 · p. 2, 8–9, 21');
    expect(bill.scan!.source('amount_ttc'), 'Voir p. 2, 8');
    expect(bill.scan!.source('energy_kwh'), 'Voir p. 9, 21');
    expect(bill.scan!.source('power_kva'), isNull);
    expect(bill.tariffLabel, 'Base');
  });

  test('une seule page sélectionnée, sans répétition sur chaque donnée', () {
    final scan = _bill({
      'page_count': 6,
      'page_numbers': [5],
      'sources': {'amount_ttc': [5]},
    }).scan!;
    expect(scan.summary, 'PDF · 1 page transmise sur 6 · p. 5');
    expect(scan.source('amount_ttc'), isNull);
  });

  test('le repère de la période recoupe le début et la fin', () {
    final scan = _bill({
      'page_count': 6,
      'page_numbers': [1, 2, 3, 4, 5, 6],
      'sources': {
        'period_start': [5, 6],
        'period_end': [1, 2],
      },
      'conflicts': ['period_end'],
    }).scan!;
    expect(scan.source('period'), 'À vérifier p. 1–2, 5–6');
    expect(scan.conflictHint, contains('Les dates de facturation diffèrent'));
  });

  test('aucun numéro inventé pour une ancienne facture ou des métadonnées invalides', () {
    expect(Bill.fromRow({'id': 'old'}).scan, isNull);
    for (final numbers in [[], [1, 1], [0, 1], [1, 4], [3, 2], [1, '2']]) {
      expect(_bill({'page_count': 3, 'page_numbers': numbers}).scan, isNull);
    }
  });

  testWidgets('le total et les kWh renvoient à leurs groupes de pages respectifs', (tester) async {
    final bill = _bill({
      'page_count': 12,
      'page_numbers': List.generate(12, (i) => i + 1),
      'batch_count': 6,
      'sources': {
        'amount_ttc': [1, 2],
        'energy_kwh': [11, 12],
      },
    });
    await _show(tester, bill, const Comparison(available: true, reason: 'keep', wellPositioned: true));
    expect(find.text('PDF · 12 pages transmises sur 12'), findsOneWidget);
    expect(find.text('Garde ton contrat'), findsOneWidget);
    expect(find.text('Voir p. 1–2'), findsOneWidget);
    expect(find.text('Voir p. 11–12'), findsOneWidget);
    expect(find.text('320 kWh'), findsOneWidget);
  });

  testWidgets('un conflit de totaux bloque aussi une offre en cache', (tester) async {
    final bill = _bill({
      'page_count': 3,
      'page_numbers': [1, 2, 3],
      'conflicts': ['amount_ttc'],
    });
    const stale = Comparison(
      available: true, reason: 'cheaper_offer', annualUser: 900,
      offers: [Offer(name: 'Ancien tarif', annualPrice: 600, checkedAt: '2026-01-01', url: 'https://example.org')],
    );
    expect(stale.hasSavings, isTrue);
    await _show(tester, bill, stale);
    expect(find.text('Lecture à vérifier'), findsOneWidget);
    expect(find.textContaining('Les totaux TTC diffèrent'), findsOneWidget);
    expect(find.text('Ancien tarif'), findsNothing);
    expect(find.text('Autres actions'), findsNothing);
  });

  testWidgets('une remise ambiguë donne une demande de prix précise, sans économie annuelle', (tester) async {
    const bill = Bill(id: 'promo', category: 'telecom_mobile', monthly: 35);
    await _show(tester, bill, const Comparison(available: false, reason: 'uncertain_discount'));
    expect(find.text('Vérifie ta remise'), findsOneWidget);
    expect(find.textContaining('la date de fin de la remise'), findsOneWidget);
    expect(find.text('Économie estimée sur 12 mois'), findsNothing);
  });

  testWidgets('si la comparaison est impossible, le motif indique le détail manquant', (tester) async {
    const bill = Bill(id: 'pdf', category: 'electricite', kwh: 320, powerKva: 6, tariffOption: 'heures_creuses');
    await _show(tester, bill, const Comparison(available: false, reason: 'insufficient_bill_data'));
    expect(find.textContaining('Il manque le détail des kWh'), findsOneWidget);
    expect(find.text('Complète la lecture'), findsOneWidget);
    expect(find.text('Copier le message'), findsNothing);
    expect(find.text('Économie estimée sur 12 mois'), findsNothing);
  });
}
