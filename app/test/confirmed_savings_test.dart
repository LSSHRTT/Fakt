import 'package:fakt/confirmed_savings.dart';
import 'package:fakt/models.dart';
import 'package:flutter_test/flutter_test.dart';

Bill b(String id, String cat, String provider, double monthly, int month) =>
    Bill(id: id, category: cat, provider: provider, monthly: monthly, createdAt: DateTime(2026, month, 5));

void main() {
  test('changement de fournisseur moins cher : économie vérifiée', () {
    final r = confirmedSavings([b('1', 'telecom_mobile', 'Free', 19.99, 1), b('2', 'telecom_mobile', 'RED', 11.99, 3)]);
    expect(r.single.perYear, 96);
    expect(r.single.from, 'Free');
  });

  test('même fournisseur ou changement plus cher : rien', () {
    expect(confirmedSavings([b('1', 'box', 'Free', 30, 1), b('2', 'box', 'free ', 25, 2)]), isEmpty);
    expect(confirmedSavings([b('1', 'box', 'Free', 25, 1), b('2', 'box', 'SFR', 30, 2)]), isEmpty);
  });

  test('le changement reste vérifié après une facture suivante chez le nouveau fournisseur', () {
    final r = confirmedSavings([
      b('1', 'electricite', 'EDF', 100, 1),
      b('2', 'electricite', 'Octopus', 90, 2),
      b('3', 'electricite', 'Octopus', 92, 3),
    ]);
    expect(r.single.perYear, 120);
  });
}
