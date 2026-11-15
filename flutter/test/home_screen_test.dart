// Tests widget de l'Accueil « Bordereau ».
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/home/presentation/home_screen.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

const _emptySpending = SpendingSummary(
  byCategory: [],
  totalScanned: 0,
  totalAnnualized: 0,
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  testWidgets('se présente comme un relevé : masthead, sections numérotées', (
    tester,
  ) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(0, 0, spending: _emptySpending),
      ),
    );
    expect(find.textContaining('Relevé de tes'), findsOneWidget);
    expect(find.text('TOTAL DES ÉCONOMIES'), findsOneWidget);
    expect(find.text('DÉPENSES ANNUALISÉES'), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('02'), findsOneWidget);
  });

  testWidgets('affiche les repères en capitales monospace', (tester) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(0, 0, spending: _emptySpending),
      ),
    );
    expect(find.textContaining('FACTURES ANALYSÉES'), findsOneWidget);
    expect(find.textContaining('SCANS RESTANTS'), findsOneWidget);
  });

  testWidgets('imprime le montant monumental et le nombre de factures', (
    tester,
  ) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(
          247,
          12,
          spending: SpendingSummary(
            byCategory: [],
            totalScanned: 600,
            totalAnnualized: 720,
          ),
        ),
      ),
    );
    expect(find.textContaining('247'), findsOneWidget);
    expect(find.text('12'), findsWidgets);
    expect(find.textContaining('TON COMPTE · 12 FACTURES'), findsOneWidget);
  });

  testWidgets('la cloche d\'alertes ouvre le feed (badge + tap)', (
    tester,
  ) async {
    var opened = false;
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        onAlerts: () => opened = true,
        alertCount: 3,
      ),
    );
    expect(find.text('3'), findsOneWidget);
    final bell = find.byTooltip('Alertes');
    expect(bell, findsOneWidget);
    await tester.tap(bell);
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('invite à scanner quand aucune dépense n\'est connue', (
    tester,
  ) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(0, 0, spending: _emptySpending),
      ),
    );
    expect(find.textContaining('SCAN TA PREMIÈRE FACTURE'), findsOneWidget);
  });

  testWidgets('affiche l\'erreur de chargement avec une relance', (tester) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        loadFailed: true,
        loadError: 'réseau indisponible',
      ),
    );
    expect(
      find.textContaining('Impossible de charger ton relevé'),
      findsOneWidget,
    );
    expect(find.textContaining('RÉESSAYER'), findsOneWidget);
  });

  testWidgets('préserve la mention de confidentialité en pied', (tester) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(0, 0, spending: _emptySpending),
      ),
    );
    await tester.dragUntilVisible(
      find.textContaining('DONNÉES CHIFFRÉES'),
      find.byType(CustomScrollView),
      const Offset(0, -200),
    );
    expect(find.textContaining('DONNÉES CHIFFRÉES'), findsOneWidget);
  });
}
