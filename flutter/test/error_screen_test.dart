// Tests widget de l'écran d'erreur / hors-ligne de marque.
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/widgets/error_screen.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'affiche titre et message par défaut, sans bouton si onRetry null',
    (tester) async {
      await _pump(tester, const AppErrorScreen());
      expect(find.text('Oups, un imprévu'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    },
  );

  testWidgets('variante offline affiche le bon libellé', (tester) async {
    await _pump(tester, const AppErrorScreen.offline());
    expect(find.text('Pas de connexion'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
  });

  testWidgets('le bouton Réessayer déclenche onRetry', (tester) async {
    var tapped = 0;
    await _pump(tester, AppErrorScreen(onRetry: () => tapped++));
    expect(find.text('Réessayer'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(tapped, 1);
  });
}
