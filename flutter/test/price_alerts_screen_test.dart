// Tests widget du feed de surveillance des prix (écran /alertes).
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/price_watch/data/price_alerts_repository.dart';
import 'package:fakt/features/price_watch/presentation/price_alerts_screen.dart';

/// Repo factice : aucune I/O réseau, on contrôle les données et on trace les
/// appels (markAllSeen, dismiss).
class _FakeRepo extends PriceAlertsRepository {
  _FakeRepo(this._alerts);
  List<PriceAlert> _alerts;
  int seenCalls = 0;
  final List<String> dismissed = [];

  @override
  Future<List<PriceAlert>> list() async => _alerts;
  @override
  Future<void> markAllSeen() async => seenCalls++;
  @override
  Future<void> dismiss(String id) async {
    dismissed.add(id);
    _alerts = _alerts.where((a) => a.id != id).toList();
  }
}

PriceAlert _alert({String id = 'a1', String cat = 'telecom_mobile'}) =>
    PriceAlert(
      id: id,
      category: cat,
      previousMonthly: 20,
      currentMonthly: 25,
      deltaMonthly: 5,
      deltaPct: 0.25,
      status: 'new',
    );

Future<void> _pump(WidgetTester tester, PriceAlertsRepository repo) async {
  await tester.pumpWidget(
    MaterialApp(home: PriceAlertsScreen(repository: repo)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('liste les alertes sans les marquer automatiquement', (
    tester,
  ) async {
    final repo = _FakeRepo([_alert()]);
    await _pump(tester, repo);

    expect(find.textContaining('Hausse détectée'), findsOneWidget);
    expect(find.textContaining('+5 €/mois'), findsOneWidget);
    expect(repo.seenCalls, 0);
  });

  testWidgets('état vide quand aucune alerte', (tester) async {
    await _pump(tester, _FakeRepo([]));
    expect(find.text('Aucune alerte'), findsOneWidget);
  });

  testWidgets('le bouton Ignorer supprime l\'alerte', (tester) async {
    final repo = _FakeRepo([_alert(id: 'x1')]);
    await _pump(tester, repo);

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ignorer'));
    await tester.pumpAndSettle();

    expect(repo.dismissed, contains('x1'));
    expect(find.text('Aucune alerte'), findsOneWidget);
  });
}
