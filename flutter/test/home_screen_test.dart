// Tests widget du Dashboard v2 (design system premium).
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/home/presentation/home_screen.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('préserve la composition éditoriale au chargement', (tester) async {
    await _pump(
      tester,
      HomeScreen(onScan: () {}, onGoPremium: () {}),
    );
    // Eyebrow date + H1 éditorial avec "économisé" italique.
    expect(find.textContaining('Bonjour'), findsOneWidget);
    expect(find.textContaining('économisé'), findsOneWidget);
    expect(find.text('Dépenses annualisées'), findsOneWidget);
    // Le CTA scan visible dans la nav flottante.
    expect(find.text('Scan'), findsOneWidget);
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
    expect(find.textContaining('Scanne ta première facture'), findsOneWidget);
  });

  testWidgets('la cloche d\'alertes ouvre le feed (badge + tap)', (tester) async {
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
    // Badge rendu (badge = "3").
    expect(find.text('3'), findsOneWidget);
    // Bouton accessible via Semantics label.
    final bell = find.byWidgetPredicate(
      (w) => w.widget is Semantics &&
          (w.widget as Semantics).properties?.label == 'Surveillance des prix',
    );
    expect(bell, findsOneWidget);
    await tester.tap(bell);
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('affiche un hero chiffre monumental quand il y a des économies', (tester) async {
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
    expect(find.textContaining('247 €'), findsOneWidget); // FaktHeroNumber
    expect(find.textContaining('€ sur l’année'), findsOneWidget);
    expect(find.textContaining('12 factures analysées'), findsOneWidget);
  });

  testWidgets(
    'préserve la confidentialité sans toucher',
    (tester) async {
      await _pump(
        tester,
        HomeScreen(onScan: () {}, onGoPremium: () {}),
      );
      expect(find.textContaining('privées'), findsOneWidget);
    },
  );
}
