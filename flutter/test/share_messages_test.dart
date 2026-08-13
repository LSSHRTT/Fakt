// Tests du message de partage des économies.
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/share/share_messages.dart';

void main() {
  test('avec économies : mentionne le montant et le site', () {
    final m = savingsShareMessage(166);
    expect(m, contains('166 €'));
    expect(m, contains('myfakt.fr'));
  });

  test('sans économie : message d\'invitation, pas de montant', () {
    final m = savingsShareMessage(0);
    expect(m, contains('gratuit'));
    expect(m.contains('/an d\'économies'), isFalse);
  });

  test('code de parrainage inclus quand fourni', () {
    final m = savingsShareMessage(120, referralCode: 'A1B2C3');
    expect(m, contains('A1B2C3'));
    expect(m, contains('parrainage'));
  });

  test('pas de bloc parrainage si code vide ou absent', () {
    expect(savingsShareMessage(120).contains('parrainage'), isFalse);
    expect(
      savingsShareMessage(120, referralCode: '').contains('parrainage'),
      isFalse,
    );
  });
}
