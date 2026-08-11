// Tests de la logique pure des quotas freemium.
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/usage/usage_limits.dart';

void main() {
  group('canScan', () {
    test('gratuit : autorisé sous le quota, bloqué au-delà', () {
      expect(canScan(usedThisMonth: 0, isPremium: false), isTrue);
      expect(
        canScan(usedThisMonth: kFreeScansPerMonth - 1, isPremium: false),
        isTrue,
      );
      expect(
        canScan(usedThisMonth: kFreeScansPerMonth, isPremium: false),
        isFalse,
      );
      expect(
        canScan(usedThisMonth: kFreeScansPerMonth + 5, isPremium: false),
        isFalse,
      );
    });

    test('premium : toujours autorisé', () {
      expect(canScan(usedThisMonth: 999, isPremium: true), isTrue);
    });
  });

  group('canGenerateLetter', () {
    test('gratuit : 1 lettre puis bloqué', () {
      expect(canGenerateLetter(usedThisMonth: 0, isPremium: false), isTrue);
      expect(canGenerateLetter(usedThisMonth: 1, isPremium: false), isFalse);
    });
    test('premium : illimité', () {
      expect(canGenerateLetter(usedThisMonth: 50, isPremium: true), isTrue);
    });
  });

  group('remaining', () {
    test('décompte, borné à 0', () {
      expect(remaining(usedThisMonth: 0, isPremium: false, limit: 3), 3);
      expect(remaining(usedThisMonth: 2, isPremium: false, limit: 3), 1);
      expect(remaining(usedThisMonth: 5, isPremium: false, limit: 3), 0);
    });
    test('premium -> -1 (illimité)', () {
      expect(remaining(usedThisMonth: 0, isPremium: true, limit: 3), -1);
    });
  });
}
