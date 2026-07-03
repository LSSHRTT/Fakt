// Tests du formatage monétaire centralisé.
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/format/money.dart';

void main() {
  group('euros', () {
    test('arrondit à l\'euro entier', () {
      expect(euros(41.6), '42 €');
      expect(euros(42), '42 €');
    });
    test('null -> placeholder', () {
      expect(euros(null), '—');
      expect(euros(null, nullPlaceholder: 'n/a'), 'n/a');
    });
  });

  group('eurosSmart', () {
    test('entier si rond', () {
      expect(eurosSmart(5), '5 €');
      expect(eurosSmart(5.0), '5 €');
    });
    test('1 décimale avec virgule sinon', () {
      expect(eurosSmart(5.4), '5,4 €');
      expect(eurosSmart(5.44), '5,4 €'); // arrondi à 1 décimale
    });
  });
}
