import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/engagement/retention_counter.dart';

void main() {
  group('daysSince', () {
    test('compte les jours entiers écoulés', () {
      final start = DateTime(2026, 6, 1, 12);
      expect(daysSince(start, DateTime(2026, 6, 1, 12)), 0);
      expect(daysSince(start, DateTime(2026, 6, 2, 12)), 1);
      expect(daysSince(start, DateTime(2026, 7, 1, 12)), 30);
    });

    test('jamais négatif (date de début dans le futur)', () {
      final start = DateTime(2026, 6, 10);
      expect(daysSince(start, DateTime(2026, 6, 1)), 0);
    });
  });

  group('loyaltyLabel', () {
    test('aujourd\'hui / singulier / pluriel', () {
      expect(loyaltyLabel(0), contains('aujourd\'hui'));
      expect(loyaltyLabel(1), contains('1 jour'));
      expect(loyaltyLabel(1), isNot(contains('1 jours')));
      expect(loyaltyLabel(12), contains('12 jours'));
    });
  });
}
