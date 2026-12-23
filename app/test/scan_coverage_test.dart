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

  test('des photos ne sont pas appelées PDF', () {
    String summary(int count, [int additions = 0]) => _bill({
      'page_count': count, 'page_numbers': [for (var i = 1; i <= count; i++) i], 'source': 'photo', 'additions': additions,
    }).scan!.summary;
    expect(summary(3), '3 pages photographiées');
    expect(summary(2, 1), '2 pages photographiées');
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
    await _show(tester, bill, Comparison.fromJson({
      'verdict': {
        'status': 'well_placed', 'current': 900, 'gap': 0, 'lowest': 900, 'highest': 1200, 'count': 5, 'notes': <String>[], 'known': {'kva': 6, 'option': 'base'},
      },
    }));
    expect(find.text('PDF · 12 pages transmises sur 12'), findsOneWidget);
    expect(find.text('Bien placé'), findsOneWidget);
    expect(find.text('Voir p. 1–2'), findsOneWidget);
    expect(find.text('Voir p. 11–12'), findsOneWidget);
    expect(find.text('320\u00a0kWh'), findsOneWidget);
  });

  testWidgets('des totaux qui se contredisent donnent une vérification, jamais une offre', (tester) async {
    final bill = _bill({
      'page_count': 3,
      'page_numbers': [1, 2, 3],
      'sources': {'amount_ttc': [1, 2]},
      'conflicts': ['amount_ttc'],
    });
    await _show(tester, bill, Comparison.fromJson({
      'verdict': {
        'status': 'question', 'questions': ['confirm'], 'doubts': ['amount_ttc'], 'notes': <String>[], 'known': {'kva': 6, 'option': 'base'},
        // Un serveur qui enverrait quand même une offre ne la ferait pas apparaître.
        'best': {'name': 'Ancien tarif', 'url': 'https://example.org', 'annual_price': 600},
      },
    }));
    expect(find.text('C’est bien ça ?'), findsOneWidget);
    expect(find.text('À vérifier p. 1–2'), findsNWidgets(2));
    expect(find.textContaining('Ancien tarif'), findsNothing);
    expect(find.text('Autres actions'), findsNothing);
  });
}
