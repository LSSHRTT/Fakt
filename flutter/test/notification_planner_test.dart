import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/notifications/notification_planner.dart';
import 'package:fakt/core/price_watch/price_increase.dart';

void main() {
  group('priceIncreaseNotif', () {
    test('compose titre + corps avec montants et %', () {
      const inc = PriceIncrease(
        category: 'telecom_mobile',
        previousMonthly: 20,
        currentMonthly: 25, // +5 €/mois, +25 %, +60 €/an
      );
      final n = priceIncreaseNotif(inc, categoryLabel: 'Mobile');
      expect(n.title, contains('Mobile'));
      expect(n.body, contains('+5 €/mois'));
      expect(n.body, contains('+25 %'));
      expect(n.body, contains('60 €/an'));
    });

    test('retombe sur la catégorie brute si pas de label', () {
      const inc = PriceIncrease(category: 'gaz', previousMonthly: 40, currentMonthly: 46);
      final n = priceIncreaseNotif(inc);
      expect(n.title, contains('gaz'));
    });
  });

  group('rescanReminderNotif', () {
    test('a un titre et un corps non vides', () {
      final n = rescanReminderNotif();
      expect(n.title.isNotEmpty, isTrue);
      expect(n.body.isNotEmpty, isTrue);
    });
  });

  group('shouldNotifyIncrease (anti-spam)', () {
    final now = DateTime(2026, 6, 1);
    test('jamais notifié -> oui', () {
      expect(shouldNotifyIncrease(lastNotified: null, now: now), isTrue);
    });
    test('notifié il y a moins de l\'écart min -> non', () {
      expect(
        shouldNotifyIncrease(lastNotified: now.subtract(const Duration(days: 3)), now: now),
        isFalse,
      );
    });
    test('notifié il y a plus de l\'écart min -> oui', () {
      expect(
        shouldNotifyIncrease(lastNotified: now.subtract(const Duration(days: 10)), now: now),
        isTrue,
      );
    });
  });
}
