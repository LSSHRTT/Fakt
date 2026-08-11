// Tests de la logique pure de filtrage/tri de l'historique.
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/history/domain/history_logic.dart';

final _bills = <Map<String, dynamic>>[
  {
    'provider_raw_name': 'EDF',
    'category': 'electricite',
    'total_amount_incl_tax': 120,
    'created_at': '2026-01-01',
  },
  {
    'provider_raw_name': 'Orange',
    'category': 'telecom_mobile',
    'total_amount_incl_tax': 20,
    'created_at': '2026-06-01',
  },
  {
    'provider_raw_name': 'MAIF',
    'category': 'assurance_auto',
    'total_amount_incl_tax': 60,
    'created_at': '2026-03-01',
  },
];

void main() {
  test('recherche par nom de fournisseur (insensible à la casse)', () {
    final r = filterAndSortBills(_bills, query: 'edf');
    expect(r.length, 1);
    expect(r.first['provider_raw_name'], 'EDF');
  });

  test('recherche par token de catégorie (« mobile » -> telecom_mobile)', () {
    final r = filterAndSortBills(_bills, query: 'mobile');
    expect(r.length, 1);
    expect(r.first['category'], 'telecom_mobile');
  });

  test('requête vide -> tout, trié par date décroissante par défaut', () {
    final r = filterAndSortBills(_bills);
    expect(r.length, 3);
    expect(r.first['provider_raw_name'], 'Orange'); // 2026-06 le plus récent
    expect(r.last['provider_raw_name'], 'EDF'); // 2026-01 le plus ancien
  });

  test('tri par montant décroissant', () {
    final r = filterAndSortBills(_bills, sort: BillSort.amountDesc);
    expect(r.map((b) => b['total_amount_incl_tax']).toList(), [120, 60, 20]);
  });

  test('tri par montant croissant', () {
    final r = filterAndSortBills(_bills, sort: BillSort.amountAsc);
    expect(r.map((b) => b['total_amount_incl_tax']).toList(), [20, 60, 120]);
  });

  test('n\'altère pas la liste d\'origine', () {
    final original = List.of(_bills);
    filterAndSortBills(_bills, sort: BillSort.amountAsc);
    expect(_bills, original); // même ordre qu'au départ
  });
}
