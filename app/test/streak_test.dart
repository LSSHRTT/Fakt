import 'package:fakt/streak.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime d(int y, int m, [int day = 15]) => DateTime(y, m, day);

void main() {
  final now = d(2026, 12, 9);

  test('aucun scan : série vide, 1 joker, 12 cases', () {
    final s = Streak.fromDates([], now: now);
    expect(s.current, 0);
    expect(s.started, isFalse);
    expect(s.jokers, Streak.startJokers);
    expect(s.months.length, 12);
    expect(s.months.last.status, MonthStatus.pending);
    expect(s.months.last.month, 12);
  });

  test('plusieurs scans dans le même mois comptent pour un', () {
    final s = Streak.fromDates([d(2026, 12, 1), d(2026, 12, 3)], now: now);
    expect(s.current, 1);
    expect(s.thisMonthDone, isTrue);
  });

  test('le mois en cours non validé ne casse pas la série', () {
    final s = Streak.fromDates([d(2026, 10), d(2026, 11)], now: now);
    expect(s.current, 2);
    expect(s.thisMonthDone, isFalse);
    expect(s.months.last.status, MonthStatus.pending);
    expect(s.atRisk, isFalse); // il reste un joker
  });

  test('un mois sauté consomme un joker sans casser la série', () {
    final s = Streak.fromDates([d(2026, 9), d(2026, 11), d(2026, 12)], now: now);
    expect(s.current, 3);
    expect(s.jokers, 0);
    expect(s.months[s.months.length - 3].status, MonthStatus.joker);
  });

  test('sans joker, un mois sauté remet la série à zéro (le record reste)', () {
    final s = Streak.fromDates([d(2026, 6), d(2026, 7), d(2026, 10)], now: now);
    // août : joker ; septembre : raté ; octobre : repart à 1 ; novembre : raté.
    expect(s.best, 2);
    expect(s.current, 0);
    expect(s.broken, isTrue);
  });

  test('3 mois validés d’affilée rendent un joker, 2 au maximum', () {
    final scans = [for (var m = 1; m <= 9; m++) d(2026, m)];
    final s = Streak.fromDates(scans, now: d(2026, 9, 20));
    expect(s.current, 9);
    expect(s.jokers, Streak.maxJokers);
  });

  test('série à risque : en cours, mois non validé, plus de joker', () {
    final s = Streak.fromDates([d(2026, 9), d(2026, 11)], now: now);
    expect(s.current, 2);
    expect(s.jokers, 0);
    expect(s.atRisk, isTrue);
  });

  test('paliers d’économies', () {
    expect(nextMilestone(0), 50);
    expect(nextMilestone(120), 250);
    expect(milestonesReached(120), 2);
    expect(nextMilestone(9999), isNull);
  });
}
