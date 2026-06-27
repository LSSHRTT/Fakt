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
  testWidgets('affiche les avantages et les deux offres', (tester) async {
    await _pump(tester, const PaywallScreen());
    expect(find.text('Scans illimités'), findsOneWidget);
    expect(find.text('2,99 €'), findsOneWidget);
    expect(find.text('19,99 €'), findsOneWidget);
    expect(find.text('Essai gratuit de 7 jours'), findsOneWidget);
  });

  testWidgets('le CTA déclenche l\'abonnement avec le plan annuel par défaut', (tester) async {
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

  testWidgets('choisir l\'offre mensuelle change le plan souscrit', (tester) async {
    String? chosen;
    await _pump(
      tester,
      PaywallScreen(onSubscribe: (plan) async => chosen = plan),
    );

    await tester.ensureVisible(find.text('2,99 €'));
    await tester.tap(find.text('2,99 €'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Essai gratuit de 7 jours'));
    await tester.tap(find.text('Essai gratuit de 7 jours'));
    await tester.pumpAndSettle();

    expect(chosen, 'month');
  });
}
