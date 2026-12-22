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

  test('le passage à Premium conserve les analyses du mois', () {
    const u = ScanUsage.premium(3);
    expect(u.isPremium, isTrue);
    expect(u.limit, 100);
    expect(u.left, 97);
    expect(u.exhausted, isFalse);
    expect(ScanUsage.free(3).isPremium, isFalse);
  });

  test('Premium atteint son plafond à la centième analyse', () {
    expect(ScanUsage.premium(99).left, 1);
    expect(ScanUsage.premium(100).exhausted, isTrue);
    expect(ScanUsage.premium(101).left, 0);
    expect(ScanUsage.free(100).left, 0);
  });

  test('retour des analyses le 1er du mois suivant', () {
    final d = ScanUsage.free(0).resetsOn;
    expect(d.day, 1);
    expect(d.isAfter(DateTime.now().toUtc()), isTrue);
  });
}
