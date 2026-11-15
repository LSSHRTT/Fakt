// Tests du dock flottant : quatre destinations + pastille de scan.
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/widgets/fakt_nav_bar.dart';

Future<void> _pump(
  WidgetTester tester, {
  required void Function(int) onTap,
  required VoidCallback onScan,
  int currentIndex = 0,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        bottomNavigationBar: FaktNavBar(
          currentIndex: currentIndex,
          onTap: onTap,
          onScan: onScan,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('expose exactement quatre destinations', (tester) async {
    await _pump(tester, onTap: (_) {}, onScan: () {});

    expect(find.text('ACCUEIL'), findsOneWidget);
    expect(find.text('BUDGET'), findsOneWidget);
    expect(find.text('FACTURES'), findsOneWidget);
    expect(find.text('RÉGLAGES'), findsOneWidget);
    // Le scan est une action, pas un onglet : aucun libellé « Scan ».
    expect(find.text('SCAN'), findsNothing);
  });

  testWidgets('sélectionner une destination remonte son index', (tester) async {
    var tapped = -1;
    await _pump(tester, onTap: (i) => tapped = i, onScan: () {});

    await tester.tap(find.text('BUDGET'));
    await tester.pumpAndSettle();
    expect(tapped, 1);

    await tester.tap(find.text('RÉGLAGES'));
    await tester.pumpAndSettle();
    expect(tapped, 3);
  });

  testWidgets('la pastille de scan lance le scan', (tester) async {
    var scans = 0;
    await _pump(tester, onTap: (_) {}, onScan: () => scans++);

    // La pastille est une action, pas un onglet : aucune entrée « Scan » dans
    // le dock, seulement une icône flottante au-dessus.
    await tester.tap(find.byIcon(Icons.document_scanner_rounded));
    await tester.pumpAndSettle();
    expect(scans, 1);
  });
}
