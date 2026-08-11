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
      const inc = PriceIncrease(
        category: 'gaz',
        previousMonthly: 40,
        currentMonthly: 46,
      );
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

  group('dailyEngagementNotif', () {
    test('titre et corps non vides pour chaque jour de l\'horizon', () {
      for (var i = 0; i < kDailyEngagementHorizonDays; i++) {
        final n = dailyEngagementNotif(i);
        expect(n.title.isNotEmpty, isTrue);
        expect(n.body.isNotEmpty, isTrue);
      }
    });

    test('les messages tournent et gèrent un index négatif', () {
      final a = dailyEngagementNotif(0);
      final b = dailyEngagementNotif(1);
      expect(
        a.title == b.title && a.body == b.body,
        isFalse,
      ); // deux jours consécutifs diffèrent

      // Rotation : en balayant l'horizon, on retombe forcément sur le 1er message.
      var cycled = false;
      for (var k = 1; k <= kDailyEngagementHorizonDays; k++) {
        if (dailyEngagementNotif(k).title == a.title &&
            dailyEngagementNotif(k).body == a.body) {
          cycled = true;
          break;
        }
      }
      expect(cycled, isTrue);

      // Index négatif : pas de crash, contenu valide.
      expect(dailyEngagementNotif(-3).title.isNotEmpty, isTrue);
    });
  });

  group('shouldNotifyIncrease (anti-spam)', () {
    final now = DateTime(2026, 6, 1);
    test('jamais notifié -> oui', () {
      expect(shouldNotifyIncrease(lastNotified: null, now: now), isTrue);
    });
    test('notifié il y a moins de l\'écart min -> non', () {
      expect(
        shouldNotifyIncrease(
          lastNotified: now.subtract(const Duration(days: 3)),
          now: now,
        ),
        isFalse,
      );
    });
    test('notifié il y a plus de l\'écart min -> oui', () {
      expect(
        shouldNotifyIncrease(
          lastNotified: now.subtract(const Duration(days: 10)),
          now: now,
        ),
        isTrue,
      );
    });
  });

  group('shouldPrimeNotifications', () {
    final now = DateTime(2026, 6, 1);
    test('déjà accepté -> jamais reproposer', () {
      expect(
        shouldPrimeNotifications(
          alreadyAccepted: true,
          lastPrompt: null,
          now: now,
        ),
        isFalse,
      );
    });
    test('jamais proposé -> oui', () {
      expect(
        shouldPrimeNotifications(
          alreadyAccepted: false,
          lastPrompt: null,
          now: now,
        ),
        isTrue,
      );
    });
    test('proposé récemment -> non (respecte l\'écart)', () {
      expect(
        shouldPrimeNotifications(
          alreadyAccepted: false,
          lastPrompt: now.subtract(const Duration(days: 2)),
          now: now,
        ),
        isFalse,
      );
    });
    test('proposé il y a longtemps -> oui', () {
      expect(
        shouldPrimeNotifications(
          alreadyAccepted: false,
          lastPrompt: now.subtract(const Duration(days: 30)),
          now: now,
        ),
        isTrue,
      );
    });
  });

  group('shouldNudgeToSettings', () {
    final now = DateTime(2026, 6, 1);
    test('jamais accepté -> pas de relance (on ne harcèle pas)', () {
      expect(
        shouldNudgeToSettings(
          primedAccepted: false,
          systemEnabled: false,
          lastNudge: null,
          now: now,
        ),
        isFalse,
      );
    });
    test('accepté mais permission coupée, jamais relancé -> oui', () {
      expect(
        shouldNudgeToSettings(
          primedAccepted: true,
          systemEnabled: false,
          lastNudge: null,
          now: now,
        ),
        isTrue,
      );
    });
    test('accepté et notifs actives -> non', () {
      expect(
        shouldNudgeToSettings(
          primedAccepted: true,
          systemEnabled: true,
          lastNudge: null,
          now: now,
        ),
        isFalse,
      );
    });
    test('relancé récemment -> non', () {
      expect(
        shouldNudgeToSettings(
          primedAccepted: true,
          systemEnabled: false,
          lastNudge: now.subtract(const Duration(days: 3)),
          now: now,
        ),
        isFalse,
      );
    });
  });
}
