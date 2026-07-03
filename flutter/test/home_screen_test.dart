// Tests widget de l'accueil : cloche d'alertes (badge) + chip de série.
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/home/presentation/home_screen.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pump(const Duration(seconds: 1)); // laisse jouer les animations
}

void main() {
  testWidgets('la cloche ouvre le feed d\'alertes', (tester) async {
    var opened = false;
    await _pump(
      tester,
      HomeScreen(onScan: () {}, onGoPremium: () {}, onAlerts: () => opened = true, alertCount: 3),
    );
    // Le badge affiche le compteur.
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byTooltip('Surveillance des prix'));
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('le chip de série s\'affiche à partir de 2 scans', (tester) async {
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
}
