import 'package:fakt/services/bill_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compteur gratuit : restantes et épuisement', () {
    expect(ScanUsage.free(0).left, 3);
    expect(ScanUsage.free(2).left, 1);
    expect(ScanUsage.free(2).exhausted, isFalse);
    expect(ScanUsage.free(3).exhausted, isTrue);
    expect(ScanUsage.free(5).left, 0);
  });

  test('Premium : jamais épuisé', () {
    const u = ScanUsage(used: 42, limit: null);
    expect(u.unlimited, isTrue);
    expect(u.exhausted, isFalse);
  });

  test('retour des analyses le 1er du mois suivant', () {
    final d = ScanUsage.free(0).resetsOn;
    expect(d.day, 1);
    expect(d.isAfter(DateTime.now().toUtc()), isTrue);
  });
}
