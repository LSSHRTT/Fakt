// Tests widget de l'accueil : cloche d'alertes (badge) + chip de série.
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/home/presentation/home_screen.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pump(const Duration(seconds: 1)); // laisse jouer les animations
}

void main() {
  testWidgets('affiche un état explicite pendant le chargement des économies', (tester) async {
    await _pump(
      tester,
      HomeScreen(onScan: () {}, onGoPremium: () {}),
    );
    expect(find.text('Tes économies arrivent ici'), findsOneWidget);
  });

  testWidgets('met le scan en avant quand aucune facture n\'est suivie', (tester) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(
          0,
          0,
          spending: SpendingSummary(
            byCategory: [],
            totalScanned: 0,
            totalAnnualized: 0,
          ),
        ),
      ),
    );
    expect(find.text('Commence par une facture'), findsOneWidget);
    expect(find.text('Scanner ma première facture'), findsOneWidget);
  });

  testWidgets('la cloche ouvre le feed d\'alertes', (tester) async {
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
    // Le badge affiche le compteur.
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byTooltip('Surveillance des prix'));
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('le chip de série s\'affiche à partir de 2 scans', (
    tester,
  ) async {
    await _pump(
      tester,
      HomeScreen(onScan: () {}, onGoPremium: () {}, streak: 4),
    );
    expect(find.textContaining('Série de 4 scans'), findsOneWidget);
  });

  testWidgets('pas de chip de série en dessous de 2', (tester) async {
    await _pump(
      tester,
      HomeScreen(onScan: () {}, onGoPremium: () {}, streak: 1),
    );
    expect(find.textContaining('Série'), findsNothing);
  });

  testWidgets(
    'bouton Partager visible avec des économies et déclenche onShare',
    (tester) async {
      var shared = false;
      await _pump(
        tester,
        HomeScreen(
          onScan: () {},
          onGoPremium: () {},
          summary: const DashboardSummary(
            166,
            2,
            spending: SpendingSummary(
              byCategory: [],
              totalScanned: 0,
              totalAnnualized: 0,
            ),
          ),
          onShare: () => shared = true,
        ),
      );
      final btn = find.text('Partager mes économies');
      expect(btn, findsOneWidget);
      await tester.ensureVisible(btn);
      await tester.tap(btn);
      await tester.pump();
      expect(shared, isTrue);
    },
  );
}
