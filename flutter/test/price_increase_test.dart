import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/price_watch/price_increase.dart';

Map<String, dynamic> bill({
  String id = 'x',
  String category = 'telecom_mobile',
  double? total,
  double? monthly,
  String? start,
  String? end,
  String? issue,
  String? created,
  String? provider,
}) => {
  'id': id,
  'category': category,
  'total_amount_incl_tax': total,
  'subscription_monthly': monthly,
  'period_start': start,
  'period_end': end,
  'issue_date': issue,
  'created_at': created,
  'provider_raw_name': provider,
};

void main() {
  group('monthlyEquivalent', () {
    test('abonnement mensuel explicite', () {
      final m = monthlyEquivalent(bill(monthly: 19.99, total: 19.99))!;
      expect(m.value, 19.99);
      expect(m.basis, PriceBasis.subscription);
    });

    test('total ramené au mois via la période', () {
      final m = monthlyEquivalent(
        bill(total: 120, start: '2026-01-01', end: '2026-03-01'),
      )!;
      // 120 € sur 59 jours -> ~61 €/mois
      expect(m.basis, PriceBasis.periodNormalized);
      expect(m.value, closeTo(120 * 30 / 59, 0.001));
    });

    test('total brut si pas de période', () {
      final m = monthlyEquivalent(bill(total: 35))!;
      expect(m.value, 35);
      expect(m.basis, PriceBasis.rawTotal);
    });

    test('null si non normalisable', () {
      expect(monthlyEquivalent(bill(total: 0)), isNull);
      expect(monthlyEquivalent(bill()), isNull);
    });
  });

  group('detectIncrease', () {
    test('hausse notable sur abonnement -> détectée', () {
      final current = bill(id: 'c', monthly: 24.99, created: '2026-06-01');
      final history = [
        bill(
          id: 'p',
          monthly: 19.99,
          created: '2026-03-01',
          provider: 'Opérateur X',
        ),
      ];
      final inc = detectIncrease(current: current, history: history)!;
      expect(inc.previousMonthly, 19.99);
      expect(inc.currentMonthly, 24.99);
      expect(inc.deltaMonthly, closeTo(5.0, 0.001));
      expect(inc.deltaPct, closeTo(5.0 / 19.99, 0.001));
      expect(inc.deltaAnnual, closeTo(60.0, 0.001));
      expect(inc.previousProvider, 'Opérateur X');
    });

    test('baisse -> pas d\'alerte', () {
      final current = bill(id: 'c', monthly: 15, created: '2026-06-01');
      final history = [bill(id: 'p', monthly: 19.99, created: '2026-03-01')];
      expect(detectIncrease(current: current, history: history), isNull);
    });

    test('hausse sous le seuil de % -> ignorée', () {
      // +2 % seulement
      final current = bill(id: 'c', monthly: 20.40, created: '2026-06-01');
      final history = [bill(id: 'p', monthly: 20.00, created: '2026-03-01')];
      expect(detectIncrease(current: current, history: history), isNull);
    });

    test('hausse sous le seuil absolu (< 1 €/mois) -> ignorée', () {
      final current = bill(id: 'c', monthly: 6.50, created: '2026-06-01');
      final history = [
        bill(id: 'p', monthly: 6.00, created: '2026-03-01'),
      ]; // +8 % mais +0,50 €
      expect(detectIncrease(current: current, history: history), isNull);
    });

    test('bases non comparables -> pas de comparaison', () {
      // courante = abonnement ; historique = total brut -> on ne compare pas.
      final current = bill(id: 'c', monthly: 30, created: '2026-06-01');
      final history = [bill(id: 'p', total: 20, created: '2026-03-01')];
      expect(detectIncrease(current: current, history: history), isNull);
    });

    test('autre catégorie -> ignorée', () {
      final current = bill(
        id: 'c',
        category: 'gaz',
        monthly: 30,
        created: '2026-06-01',
      );
      final history = [
        bill(
          id: 'p',
          category: 'telecom_mobile',
          monthly: 10,
          created: '2026-03-01',
        ),
      ];
      expect(detectIncrease(current: current, history: history), isNull);
    });

    test('choisit la facture antérieure la PLUS récente', () {
      final current = bill(id: 'c', monthly: 30, created: '2026-06-01');
      final history = [
        bill(id: 'old', monthly: 10, created: '2026-01-01'),
        bill(id: 'recent', monthly: 25, created: '2026-04-01'),
      ];
      final inc = detectIncrease(current: current, history: history)!;
      expect(inc.previousMonthly, 25); // la plus récente, pas la plus ancienne
    });

    test('ignore les factures postérieures ou la courante elle-même', () {
      final current = bill(id: 'c', monthly: 30, created: '2026-06-01');
      final history = [
        bill(id: 'c', monthly: 30, created: '2026-06-01'), // elle-même
        bill(id: 'future', monthly: 10, created: '2026-09-01'), // postérieure
      ];
      expect(detectIncrease(current: current, history: history), isNull);
    });
  });
}
