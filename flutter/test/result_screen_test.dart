// Tests widget de l'écran Résultat (docs/03 §4).
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' hide ComparisonResult;
import 'package:fakt/features/extraction/domain/bill.dart';
import 'package:fakt/features/result/presentation/result_screen.dart';

Bill _bill({double? amount, double conf = 0.9, String? plan}) => Bill(
  category: BillCategory.telecom_mobile,
  provider: const ProviderInfo(name: 'Orange', rawName: 'Orange'),
  billing: Billing(totalAmountInclTax: amount),
  contract: Contract(planName: plan),
  confidence: Confidence(overall: conf, totalAmount: conf),
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  // Surface haute : tout le contenu (jauge incluse) tient sans scroll, ce qui
  // évite la construction paresseuse du ListView de masquer les boutons du bas.
  tester.view.physicalSize = const Size(1200, 2800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('économie positive : affiche le montant et le CTA changement', (
    tester,
  ) async {
    await _pump(
      tester,
      ResultScreen(
        bill: _bill(amount: 30, plan: 'Forfait 100 Go'),
        comparison: const ComparisonResult(
          comparisonAvailable: true,
          annualCostUser: 360,
          marketAvgAnnual: 240,
          savingsVsAvg: 120,
          isWellPositioned: false,
        ),
      ),
    );

    expect(find.text('Économie potentielle'), findsOneWidget);
    expect(find.textContaining('120 €'), findsWidgets);
    expect(find.textContaining('Changer'), findsOneWidget);
    expect(find.text('Générer ma lettre de résiliation'), findsOneWidget);
  });

  testWidgets('utilisateur bien placé : pas de CTA changement', (tester) async {
    await _pump(
      tester,
      ResultScreen(
        bill: _bill(amount: 10),
        comparison: const ComparisonResult(
          comparisonAvailable: true,
          annualCostUser: 120,
          marketAvgAnnual: 240,
          savingsVsAvg: 0,
          isWellPositioned: true,
        ),
      ),
    );

    expect(find.textContaining('bien placé'), findsOneWidget);
    expect(find.textContaining('Changer'), findsNothing);
  });

  testWidgets(
    'comparaison indisponible : bandeau d\'info, pas de chiffres marché',
    (tester) async {
      await _pump(
        tester,
        ResultScreen(
          bill: _bill(amount: 50),
          comparison: const ComparisonResult(comparisonAvailable: false),
        ),
      );

      expect(find.textContaining('Comparaison indisponible'), findsOneWidget);
      expect(find.text('Moyenne du marché'), findsNothing);
    },
  );

  testWidgets('faible confiance : affiche l\'avertissement de vérification', (
    tester,
  ) async {
    await _pump(
      tester,
      ResultScreen(
        bill: _bill(amount: 50, conf: 0.4),
        comparison: const ComparisonResult(comparisonAvailable: false),
      ),
    );

    expect(find.textContaining('Lecture incertaine'), findsOneWidget);
  });

  testWidgets('le CTA lettre déclenche bien le callback', (tester) async {
    var tapped = false;
    await _pump(
      tester,
      ResultScreen(
        bill: _bill(amount: 50),
        comparison: const ComparisonResult(comparisonAvailable: false),
        onGenerateLetter: () => tapped = true,
      ),
    );

    await tester.tap(find.text('Générer ma lettre de résiliation'));
    await tester.pump();
    expect(tapped, isTrue);
  });
}
