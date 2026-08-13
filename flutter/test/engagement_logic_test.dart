// Tests de la logique pure de rétention/engagement.
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/engagement/engagement_logic.dart';

EngagementSnapshot _snap({
  int scanCount = 1,
  int letterCount = 0,
  int lastSavings = 0,
  bool isPremium = false,
  bool ratingRequested = false,
  bool firstSavingCelebrated = false,
}) => EngagementSnapshot(
  scanCount: scanCount,
  letterCount: letterCount,
  lastSavings: lastSavings,
  isPremium: isPremium,
  ratingRequested: ratingRequested,
  firstSavingCelebrated: firstSavingCelebrated,
);

void main() {
  group('postScanNudge', () {
    test('1re économie -> célébration', () {
      expect(
        postScanNudge(_snap(lastSavings: 120)),
        PostScanNudge.celebrateSaving,
      );
    });

    test('économie + pas premium, déjà célébré -> upsell premium', () {
      expect(
        postScanNudge(_snap(lastSavings: 120, firstSavingCelebrated: true)),
        PostScanNudge.goPremium,
      );
    });

    test('premium ne reçoit pas d\'upsell', () {
      expect(
        postScanNudge(
          _snap(lastSavings: 120, firstSavingCelebrated: true, isPremium: true),
        ),
        PostScanNudge.none,
      );
    });

    test('utilisateur engagé (3 scans) sans économie -> demande de note', () {
      expect(
        postScanNudge(_snap(scanCount: 3, lastSavings: 0)),
        PostScanNudge.rateApp,
      );
    });

    test('note déjà demandée -> plus rien', () {
      expect(
        postScanNudge(
          _snap(scanCount: 5, lastSavings: 0, ratingRequested: true),
        ),
        PostScanNudge.none,
      );
    });

    test('1 lettre générée -> demande de note', () {
      expect(
        postScanNudge(_snap(scanCount: 1, letterCount: 1, lastSavings: 0)),
        PostScanNudge.rateApp,
      );
    });
  });

  group('shouldRemindToScan', () {
    test('jamais scanné -> pas de relance', () {
      expect(
        shouldRemindToScan(
          scanCount: 0,
          daysSinceLastScan: 30,
          daysSinceLastReminder: 30,
        ),
        isFalse,
      );
    });

    test('encore actif (< 14 j) -> pas de relance', () {
      expect(
        shouldRemindToScan(
          scanCount: 3,
          daysSinceLastScan: 5,
          daysSinceLastReminder: 30,
        ),
        isFalse,
      );
    });

    test('inactif + pas relancé récemment -> relance', () {
      expect(
        shouldRemindToScan(
          scanCount: 3,
          daysSinceLastScan: 20,
          daysSinceLastReminder: 10,
        ),
        isTrue,
      );
    });

    test('inactif mais déjà relancé cette semaine -> pas de relance', () {
      expect(
        shouldRemindToScan(
          scanCount: 3,
          daysSinceLastScan: 20,
          daysSinceLastReminder: 2,
        ),
        isFalse,
      );
    });
  });

  group('computeScanStreak', () {
    test('premier scan (série précédente 0) -> 1', () {
      expect(computeScanStreak(previousStreak: 0, daysSinceLastScan: 999), 1);
    });
    test('scan dans la fenêtre -> +1', () {
      expect(computeScanStreak(previousStreak: 3, daysSinceLastScan: 10), 4);
    });
    test('scan hors fenêtre -> redémarre à 1', () {
      expect(computeScanStreak(previousStreak: 5, daysSinceLastScan: 20), 1);
    });
    test('scan pile à la limite -> prolonge', () {
      expect(
        computeScanStreak(
          previousStreak: 2,
          daysSinceLastScan: kStreakMaxGapDays,
        ),
        3,
      );
    });
  });

  group('newSavingsMilestone', () {
    test('sous le 1er palier -> null', () {
      expect(newSavingsMilestone(30, 0), isNull);
    });
    test('franchit un palier -> le retourne', () {
      expect(newSavingsMilestone(120, 0), 100);
    });
    test('renvoie le plus grand palier nouvellement franchi', () {
      expect(newSavingsMilestone(600, 0), 500);
    });
    test('déjà célébré -> pas de régression ni de doublon', () {
      expect(newSavingsMilestone(120, 100), isNull);
      expect(newSavingsMilestone(300, 100), 250);
    });
  });
}
