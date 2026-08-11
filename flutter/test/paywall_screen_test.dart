// Tests widget de l'écran Premium (paywall).
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/premium/presentation/paywall_screen.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('affiche le comparatif et les deux offres', (tester) async {
    await _pump(tester, const PaywallScreen());
    expect(find.text('Surveillance 24/7'), findsOneWidget);
    expect(find.text('4,99 €'), findsOneWidget);
    expect(find.text('1,66 €'), findsOneWidget);
    expect(find.text('Essai gratuit de 7 jours'), findsOneWidget);
  });

  testWidgets(
    'headline d\'aversion à la perte basée sur les vraies économies',
    (tester) async {
      await _pump(tester, const PaywallScreen(savingsFound: 166));
      expect(find.textContaining('166', findRichText: true), findsWidgets);
    },
  );

  testWidgets('le CTA déclenche l\'abonnement avec le plan annuel par défaut', (
    tester,
  ) async {
    String? chosen;
    await _pump(
      tester,
      PaywallScreen(onSubscribe: (plan) async => chosen = plan),
    );

    await tester.ensureVisible(find.text('Essai gratuit de 7 jours'));
    await tester.tap(find.text('Essai gratuit de 7 jours'));
    await tester.pumpAndSettle();

    expect(chosen, 'year');
  });

  testWidgets('choisir l\'offre mensuelle change le plan souscrit', (
    tester,
  ) async {
    String? chosen;
    await _pump(
      tester,
      PaywallScreen(onSubscribe: (plan) async => chosen = plan),
    );

    await tester.ensureVisible(find.text('4,99 €'));
    await tester.tap(find.text('4,99 €'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Essai gratuit de 7 jours'));
    await tester.tap(find.text('Essai gratuit de 7 jours'));
    await tester.pumpAndSettle();

    expect(chosen, 'month');
  });
}
